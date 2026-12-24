"
One or more line breaks between two items. A count above one means blank lines. The blank lines start after firstStop. A comma on its own line does not count as a blank line.

((TOMLSyntaxReader parse: 'a = 1', String lf, String lf, 'b = 2') children at: 2) count.
"
Class {
	#name : 'TOMLLineBreakNode',
	#superclass : 'TOMLSyntaxNode',
	#instVars : [
		'count',
		'run',
		'firstStop'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'accessing' }
TOMLLineBreakNode >> count [

	^ count
]

{ #category : 'building' }
TOMLLineBreakNode >> endRun [
	"A comma follows. A line break after it does not add a blank line to those before it."

	run := 0
]

{ #category : 'testing' }
TOMLLineBreakNode >> endsGroup [

	^ count > 1
]

{ #category : 'testing' }
TOMLLineBreakNode >> endsGroupIn: aStyle [
	"A style without blank lines joins the groups. Align them together at once, or a second format would change them again."

	^ self endsGroup and: [ aStyle allowedBlankLines > 0 ]
]

{ #category : 'building' }
TOMLLineBreakNode >> extendTo: last [

	stop := last.
	run := run + 1.
	count := count max: run
]

{ #category : 'accessing' }
TOMLLineBreakNode >> firstStop [

	^ firstStop
]

{ #category : 'initialization' }
TOMLLineBreakNode >> from: first to: last [

	super from: first to: last.
	firstStop := last.
	count := run := 1
]

{ #category : 'testing' }
TOMLLineBreakNode >> isItem [

	^ false
]

{ #category : 'testing' }
TOMLLineBreakNode >> isLineBreak [

	^ true
]

{ #category : 'formatting' }
TOMLLineBreakNode >> layoutLineIn: aLayout [

	aLayout layoutLineBreaks: self
]
