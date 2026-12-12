import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/Commodore.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');

// Enter BASIC directly, without the TV, keyboard or sound hardware.
const methods = `
	parts = {output: {}};
	output = [];
	say(text, target) {
		if (target === this.parts.output) {
			this.output.push(text);
		}
	}

	enter(text) {
		if (this.#waiting) {
			this.#finishInput(text);
		} else {
			this.#enterLine(text);
		}

		this.#runStatements(500);
	}

	statement(text) {
		this.#lineIndex = 0;
		this.#tokens = tokenize(text);
		this.#position = 0;
		this.#executeStatement();
	}

	evaluate(text) {
		this.#tokens = tokenize(text);
		this.#position = 0;
		return this.#evaluate();
	}

	type(text) {
		this.#isPowered = true;
		this.#screenMode = 'basic';
		this.#isRunning = true;
		for (const key of text) {
			this.#pressKey(key);
		}
	}

	advance(ticks) {
		this.#jiffies += ticks;
	}
`;
const Commodore = vm.runInNewContext(source.replace('extends GeoCitiesElement {', 'extends GeoCitiesElement {' + methods).replace(/customElements\.define\(.+/, 'GeoCitiesCommodore'), {GeoCitiesElement: class {}});

test('POKE 198,0 discards pending keys before GET', () => {
	const computer = new Commodore();
	computer.type('AB');
	assert.equal(computer.evaluate('PEEK(198)'), 2);
	computer.statement('POKE 198,0');
	assert.equal(computer.evaluate('PEEK(198)'), 0);
	computer.type('C');
	computer.statement('GET A$,B$');
	assert.equal(computer.evaluate('A$'), 'C');
	assert.equal(computer.evaluate('B$'), '');
});

test('the ten key buffer is shared by typing, PEEK, POKE and GET', () => {
	const computer = new Commodore();
	computer.type('ABCDEFGHIJK');
	assert.equal(computer.evaluate('PEEK(198)'), 10);
	assert.equal(computer.evaluate('PEEK(640)'), 74);
	computer.statement('GET A$');
	assert.equal(computer.evaluate('PEEK(631)'), 66);
	computer.statement('POKE 631,90');
	computer.statement('POKE 198,1');
	computer.statement('GET A$,B$');
	assert.equal(computer.evaluate('A$'), 'Z');
	assert.equal(computer.evaluate('B$'), '');
	assert.equal(computer.evaluate('PEEK(198)'), 0);
});

test('the clock bytes roll over at midnight together with TI and TI$', () => {
	const computer = new Commodore();
	computer.statement('TI$="235959"');
	for (const ticks of [0, 59, 1, 60]) {
		computer.advance(ticks);
		assert.equal(computer.evaluate('PEEK(160)*65536+PEEK(161)*256+PEEK(162)'), computer.evaluate('TI'));
	}

	assert.equal(computer.evaluate('TI$'), '000001');
});

test('BASIC detects overflow in literals, conversion, functions and arithmetic', () => {
	const computer = new Commodore();
	for (const expression of ['2E38', '-1E39', '1E20*1E20', 'VAL("9E99")', 'EXP(90)', '2^127']) {
		assert.throws(() => computer.evaluate(expression), /OVERFLOW/, expression);
	}

	assert.equal(computer.evaluate('1E38'), 1e38);
	assert.equal(computer.evaluate('-1E38'), -1e38);
});

test('INPUT reports overflow and returns to the prompt without storing the number', () => {
	const computer = new Commodore();
	computer.enter('10 INPUT A');
	computer.enter('RUN');
	computer.enter('2E38');
	assert.match(computer.output.at(-1), /OVERFLOW +ERROR IN 10/);
	assert.equal(computer.evaluate('A'), 0);
	computer.enter('PRINT 42');
	assert.equal(computer.output.at(-1), '42');
});

test('NEXT checks the increment before storing it, even on the last iteration', () => {
	const computer = new Commodore();
	computer.statement('FOR I=1E38 TO 1E38 STEP 1E38');
	assert.throws(() => computer.statement('NEXT I'), /OVERFLOW/);
	assert.equal(computer.evaluate('I'), 1e38);
});

test('direct and computed subroutine calls enforce the same stack limit', () => {
	for (const statement of ['GOSUB 10', 'ON 1 GOSUB 10']) {
		const computer = new Commodore();
		computer.enter('10 ' + statement);
		computer.enter('RUN');
		assert.match(computer.output.at(-1), /OUT OF MEMORY +ERROR IN 10/, statement);
	}
});

test('DEF FN requires numeric arguments and results and restores its parameter on errors', () => {
	const computer = new Commodore();
	assert.throws(() => computer.statement('DEF FNA(X$)=42'), /TYPE MISMATCH/);
	computer.statement('X=12');
	computer.statement('DEF FNB(X)="abc"');
	assert.throws(() => computer.evaluate('FNB(1)'), /TYPE MISMATCH/);
	assert.equal(computer.evaluate('X'), 12);
	computer.statement('DEF FNB(X)=X*2');
	assert.equal(computer.evaluate('FNB(3)+X'), 18);
});

test('a user function validates its whole expression when called', () => {
	const computer = new Commodore();
	computer.statement('DEF FNA(X)=X 1');
	assert.throws(() => computer.evaluate('FNA(2)'), /SYNTAX/);
	computer.statement('DEF FNA(X)=X+1:B=9');
	assert.equal(computer.evaluate('FNA(4)'), 5);
});

test('writing any clock byte changes the same timer read by TI, TI$ and PEEK', () => {
	const computer = new Commodore();
	computer.advance(0.5);
	for (const [address, byte, expected] of [[162, 60, 60], [160, 1, 65596], [161, 1, 65852], [160, 0, 316], [161, 0, 60]]) {
		computer.statement(`POKE ${address},${byte}`);
		assert.equal(computer.evaluate('TI'), expected);
		assert.equal(computer.evaluate(`PEEK(${address})`), byte);
	}

	assert.equal(computer.evaluate('TI$'), '000001');
	computer.advance(0.5);
	assert.equal(computer.evaluate('TI'), 61);
});

test('a recursive function reports a BASIC error and unwinds local parameters', () => {
	const computer = new Commodore();
	computer.statement('X=42');
	computer.statement('DEF FNA(X)=FNA(X)');
	assert.throws(() => computer.evaluate('FNA(2)'), /OUT OF MEMORY/);
	computer.statement('DEF FNA(X)=FNB(X)');
	computer.statement('DEF FNB(Y)=FNA(Y)');
	assert.throws(() => computer.evaluate('FNA(2)'), /OUT OF MEMORY/);
	assert.equal(computer.evaluate('X'), 42);
	assert.equal(computer.evaluate('Y'), 0);
	computer.statement('DEF FNB(Y)=Y+1');
	assert.equal(computer.evaluate('FNA(FNA(2))'), 4);
});

test('power accepts explicit signs and retains left to right evaluation', () => {
	const computer = new Commodore();
	for (const [expression, expected] of [['2^+3', 8], ['2^-3', 0.125], ['-2^+2', -4], ['2^+3^2', 64], ['2^+(1+2)', 8]]) {
		assert.equal(computer.evaluate(expression), expected);
	}
	assert.throws(() => computer.evaluate('2^+'), /SYNTAX/);
});

test('line references obey the same range as stored lines', () => {
	const computer = new Commodore();
	for (const target of ['64000', '99999', '1.5', '1E99']) {
		assert.throws(() => computer.statement(`GOTO ${target}`), /SYNTAX/);
		assert.throws(() => computer.statement(`ON 0 GOSUB 10,${target}`), /SYNTAX/);
	}
	computer.statement('ON 0 GOTO 0,63999');
	assert.throws(() => computer.statement('GOTO 63999'), /UNDEF/);
});

test('a malformed decimal cannot quietly lose digits in a BASIC expression', () => {
	const computer = new Commodore();
	for (const expression of ['1.2.3', '1..', '..1', '.1.2E3']) {
		assert.throws(() => computer.evaluate(expression), /SYNTAX/);
	}
	assert.equal(computer.evaluate('1.+.5E-1'), 1.05);
	assert.equal(computer.evaluate('VAL("1.2.3")'), 1.2);
	assert.equal(computer.evaluate('VAL(" +.2E2X")'), 20);
	assert.equal(computer.evaluate('VAL("Z")'), 0);
	assert.equal(computer.evaluate('1E+2+2'), 102);
});

test('a cold start resets the BASIC timer and keyboard together with memory', () => {
	const computer = new Commodore();
	computer.parts = {driveLight: {dataset: {}}};
	computer.statement('TI$="123456"');
	computer.type('Z');
	computer.statement('SYS 64738');
	assert.equal(computer.evaluate('TI'), 0);
	assert.equal(computer.evaluate('TI$'), '000000');
	assert.equal(computer.evaluate('PEEK(198)'), 0);
	computer.advance(60);
	assert.equal(computer.evaluate('TI$'), '000001');
});

test('names keep two significant characters, suffixes and errors across statements', () => {
	const computer = new Commodore();
	computer.statement('ABC=41');
	computer.statement('AB$="hello"');
	computer.statement('AB%=5.5');
	assert.equal(computer.evaluate('AB'), 41);
	assert.equal(computer.evaluate('ABC$'), 'hello');
	assert.equal(computer.evaluate('ABC%'), 5);
	for (const statement of ['DIM 2(4)', 'FOR 3=1 TO 2', 'NEXT X,3', 'DEF FN1(X)=X', 'DEF FNA(3)=3', 'GET A$,1']) {
		assert.throws(() => computer.statement(statement), /SYNTAX/, statement);
	}
});

test('nested subscripts and multiple references consume only their own commas', () => {
	const computer = new Commodore();
	computer.statement('DIM A(1,2),B(3,4),C$(1)');
	computer.statement('A(1,2)=3');
	computer.statement('B(A(1,2),4)=7');
	assert.equal(computer.evaluate('B(3,4)'), 7);
	assert.equal(computer.evaluate('B(3,3)'), 0);
	computer.type('Q5');
	computer.statement('GET C$(1),A(1,1)');
	assert.equal(computer.evaluate('C$(1)'), 'Q');
	assert.equal(computer.evaluate('A(1,1)'), 5);
	assert.throws(() => computer.evaluate('B(4,0)'), /BAD SUBSCRIPT/);
	assert.throws(() => computer.statement('DIM X(2,)'), /SYNTAX/);
	assert.throws(() => computer.statement('ON 0 GOTO 1,'), /SYNTAX/);
	computer.statement('ON 0 GOTO 10,20,30');
});

test('the limits for a string expression apply to all concatenation steps', () => {
	const computer = new Commodore();
	computer.statement('A$="123456789012345"');
	for (let index = 0; index < 4; index++) {
		computer.statement('A$=A$+A$');
	}

	assert.equal(computer.evaluate('LEN(A$+LEFT$(A$,15))'), 255);
	assert.throws(() => computer.evaluate('LEN(A$+LEFT$(A$,16))'), /STRING TOO LONG/);
});
