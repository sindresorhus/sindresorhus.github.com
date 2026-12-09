// The WebGL setup of the canvases that draw one shader over their whole area, like the glass of the apps page and the galaxy of the home page.

// Two triangles that cover the canvas, from the corners in `position`.
const vertexShader = `
	attribute vec2 position;

	void main() {
		gl_Position = vec4(position, 0.0, 1.0);
	}
`;

/**
Prepares a program that draws the fragment shader over the whole canvas with `gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)`. It compiles and links the shaders and gives the program the corners of the canvas. Returns the program so the caller can set up its uniforms and other state, like blending. Returns `undefined` when setup fails, like when the device cannot compile the shaders or allocate the vertex buffer.

The GPU can lose the canvas, like after the device sleeps. This removes the program and all the state. The caller stops drawing on `webglcontextlost` and prevents the default event action to request restoration. On `webglcontextrestored`, the caller creates a new program and sets up its state before drawing again.
*/
export function createShaderProgram(gl, fragment) {
	const program = gl.createProgram();
	if (!program) {
		return;
	}

	for (const [type, source] of [[gl.VERTEX_SHADER, vertexShader], [gl.FRAGMENT_SHADER, fragment]]) {
		const shader = gl.createShader(type);
		if (!shader) {
			gl.deleteProgram(program);
			return;
		}

		gl.shaderSource(shader, source);
		gl.compileShader(shader);
		gl.attachShader(program, shader);
		// The program keeps the shader alive for linking.
		gl.deleteShader(shader);
	}

	gl.linkProgram(program);

	const buffer = gl.getProgramParameter(program, gl.LINK_STATUS) && gl.createBuffer();
	if (!buffer) {
		gl.deleteProgram(program);
		return;
	}

	gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
	const corners = new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]);
	gl.bufferData(gl.ARRAY_BUFFER, corners, gl.STATIC_DRAW);

	// Creating a buffer object does not allocate storage for its data.
	if (gl.getBufferParameter(gl.ARRAY_BUFFER, gl.BUFFER_SIZE) !== corners.byteLength) {
		gl.deleteBuffer(buffer);
		gl.deleteProgram(program);
		return;
	}

	gl.useProgram(program);
	const position = gl.getAttribLocation(program, 'position');
	gl.enableVertexAttribArray(position);
	gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);
	return program;
}

/**
Calls `frame(time)` at most 30 times a second while the canvas is on screen, the tab is visible, and `canRun()` is true, like when the shaders are set up. The time is in seconds from `startTime`, and it does not move while the loop is paused, so the drawing continues where it stopped. A long gap, like after a stall, counts as 100 ms. Call `update()` after a change that `canRun()` reads, like a lost canvas. Returns `update`, the `time`, and whether it `isRunning`.
*/
export function shaderLoop(canvas, {frame, canRun, startTime = 0}) {
	let time = startTime;
	let lastFrameTime = 0;
	let animationFrame;
	let isOnScreen = false;

	const animate = now => {
		animationFrame = requestAnimationFrame(animate);

		if (now - lastFrameTime < 1000 / 31) {
			return;
		}

		time += Math.min(now - lastFrameTime, 100) / 1000;
		lastFrameTime = now;
		frame(time);
	};

	const update = () => {
		const shouldRun = isOnScreen && !document.hidden && canRun();

		if (shouldRun === (animationFrame !== undefined)) {
			return;
		}

		if (shouldRun) {
			lastFrameTime = performance.now();
			animationFrame = requestAnimationFrame(animate);
		} else {
			cancelAnimationFrame(animationFrame);
			animationFrame = undefined;
		}
	};

	new IntersectionObserver(entries => {
		isOnScreen = entries.at(-1).isIntersecting;
		update();
	}).observe(canvas);

	document.addEventListener('visibilitychange', update);

	return {
		update,
		get time() {
			return time;
		},
		get isRunning() {
			return animationFrame !== undefined;
		},
	};
}
