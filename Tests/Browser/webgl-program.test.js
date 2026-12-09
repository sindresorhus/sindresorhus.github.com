import assert from 'node:assert/strict';
import test from 'node:test';
import {createShaderProgram} from '../../public/scripts/webgl.js';

function graphicsContext(failure) {
	const program = {name: 'program'};
	const buffer = {name: 'buffer'};
	const shaders = [];
	const deletedShaders = [];
	const deletedPrograms = [];
	const deletedBuffers = [];
	const actions = [];
	return {
		VERTEX_SHADER: 'vertex',
		FRAGMENT_SHADER: 'fragment',
		LINK_STATUS: 'linked',
		ARRAY_BUFFER: 'vertices',
		BUFFER_SIZE: 'buffer-size',
		STATIC_DRAW: 'static',
		FLOAT: 'float',
		program,
		buffer,
		shaders,
		deletedShaders,
		deletedPrograms,
		deletedBuffers,
		actions,
		createProgram: () => failure === 'program' ? null : program,
		createShader(type) {
			if (failure === type) {
				return null;
			}

			const shader = {type};
			shaders.push(shader);
			return shader;
		},
		createBuffer: () => failure === 'buffer' ? null : buffer,
		shaderSource() {},
		compileShader() {},
		attachShader() {},
		deleteShader: shader => deletedShaders.push(shader),
		linkProgram() {},
		getProgramParameter: () => failure !== 'link',
		deleteProgram: program => deletedPrograms.push(program),
		useProgram: program => actions.push(['use', program]),
		bindBuffer: (target, buffer) => actions.push(['bind', target, buffer]),
		bufferData: (target, values) => actions.push(['fill', target, [...values]]),
		getBufferParameter: () => failure === 'buffer storage' ? 0 : 32,
		deleteBuffer: buffer => deletedBuffers.push(buffer),
		getAttribLocation: () => 0,
		enableVertexAttribArray() {},
		vertexAttribPointer() {},
	};
}

test('a failed vertex buffer keeps the shader program out of service', () => {
	const gl = graphicsContext('buffer');
	assert.equal(createShaderProgram(gl, ''), undefined);
	assert.deepEqual(gl.actions, []);
	assert.deepEqual(gl.deletedPrograms, [gl.program]);
});

test('a context that cannot create a program allocates no shaders', () => {
	const gl = graphicsContext('program');
	assert.equal(createShaderProgram(gl, ''), undefined);
	assert.deepEqual(gl.shaders, []);
	assert.deepEqual(gl.actions, []);
});

test('a vertex buffer without storage releases the buffer and program', () => {
	const gl = graphicsContext('buffer storage');
	assert.equal(createShaderProgram(gl, ''), undefined);
	assert.deepEqual(gl.deletedPrograms, [gl.program]);
	assert.deepEqual(gl.deletedBuffers, [gl.buffer]);
	assert.ok(!gl.actions.some(([action]) => action === 'use'));
});

test('a failed shader or link releases the partial program and shaders', () => {
	for (const failure of ['vertex', 'fragment', 'link']) {
		const gl = graphicsContext(failure);
		assert.equal(createShaderProgram(gl, ''), undefined);
		assert.deepEqual(gl.actions, []);
		assert.deepEqual(gl.deletedPrograms, [gl.program]);
		assert.deepEqual(gl.deletedShaders, gl.shaders);
	}
});

test('a complete program releases shader handles and configures the quad', () => {
	const gl = graphicsContext();
	assert.equal(createShaderProgram(gl, ''), gl.program);
	assert.deepEqual(gl.deletedShaders, gl.shaders);
	assert.deepEqual(gl.deletedPrograms, []);
	assert.deepEqual(gl.actions, [
		['bind', 'vertices', gl.buffer],
		['fill', 'vertices', [-1, -1, 1, -1, -1, 1, 1, 1]],
		['use', gl.program],
	]);
});
