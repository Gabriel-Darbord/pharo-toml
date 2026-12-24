"Run the Pharo examples of docs/formatting.md. An example can say on its last line that it signals an error."
| text start count |
text := 'formatting.md' asFileReference contents withUnixLineEndings.
start := 1.
count := 0.
[ (start := text findString: '```smalltalk' , String lf startingAt: start) > 0 ] whileTrue: [
	| stop code expected actual |
	start := start + 13.
	stop := text findString: '```' startingAt: start.
	code := text copyFrom: start to: stop - 1.
	expected := (code includesSubstring: '"signals TOMLFormatError"') ifTrue: [ TOMLFormatError ].
	actual := [
	          Smalltalk compiler evaluate: code.
	          nil ] on: Error do: [ :error | error class ].
	actual = expected ifFalse: [ Error signal: 'Expected ' , expected printString , ' but got ' , actual printString , ' in: ' , code ].
	count := count + 1.
	start := stop + 3 ].
count = 0 ifTrue: [ Error signal: 'No example found' ].
Stdio stdout print: count; nextPutAll: ' examples ran'; lf.
