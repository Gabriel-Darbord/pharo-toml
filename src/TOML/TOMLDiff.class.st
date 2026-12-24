"
I write replacements in a text as a unified diff, with three lines of context. The patch and git apply commands can read it.

(TOMLDiff source: 'a=1' replacements: { (2 to: 2) -> ' = ' }) textFor: 'settings.toml'

I start from known replacements, so I do not search for common lines in the whole text. A line ends with a line feed; a carriage return is part of the line.
"
Class {
	#name : 'TOMLDiff',
	#superclass : 'Object',
	#instVars : [
		'source',
		'replacements',
		'lineStarts',
		'blocks',
		'shift',
		'out'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'instance creation' }
TOMLDiff class >> source: aString replacements: associations [

	^ self new
		  source: aString replacements: associations;
		  yourself
]

{ #category : 'private' }
TOMLDiff >> blockFrom: firstLine to: lastLine with: changes [
	"Leave out the lines that are the same at the start and at the end."

	| first last old new same |
	first := lineStarts at: firstLine ifAbsent: [ 1 ].
	last := self lastPositionOf: lastLine.
	old := self linesIn: (source copyFrom: first to: last).
	new := self linesIn: (self textFrom: first to: last with: changes).
	same := 0.
	[ same < (old size min: new size) and: [ (old at: same + 1) = (new at: same + 1) ] ] whileTrue: [ same := same + 1 ].
	old := old allButFirst: same.
	new := new allButFirst: same.
	[ old isNotEmpty and: [ new isNotEmpty and: [ old last = new last ] ] ] whileTrue: [
			old := old allButLast.
			new := new allButLast ].
	^ (firstLine + same to: firstLine + same + old size - 1) -> new
]

{ #category : 'private' }
TOMLDiff >> contextSize [

	^ 3
]

{ #category : 'private' }
TOMLDiff >> findBlocks [
	"Answer associations from an interval of source lines to the lines that replace them. Changes in the same line are in the same block."

	| spans |
	spans := OrderedCollection new.
	replacements do: [ :each |
			| first last |
			first := (self lineAt: each key first) max: 1.
			last := self lineAt: each key last + 1.
			(spans isNotEmpty and: [ first <= spans last key last ])
				ifTrue: [
						spans last key: (spans last key first to: last).
						spans last value add: each ]
				ifFalse: [ spans add: (first to: last) -> (OrderedCollection with: each) ] ].
	^ spans collect: [ :each | self blockFrom: each key first to: each key last with: each value ]
]

{ #category : 'private' }
TOMLDiff >> findLineStarts [
	"The position after a final line feed starts no line."

	| starts |
	starts := OrderedCollection new.
	source ifNotEmpty: [ starts add: 1 ].
	1 to: source size - 1 do: [ :i | (source at: i) = Character lf ifTrue: [ starts add: i + 1 ] ].
	^ starts
]

{ #category : 'private' }
TOMLDiff >> groupBlocks [
	"Two blocks share a hunk when their lines of context touch."

	| hunks |
	hunks := OrderedCollection new.
	blocks do: [ :each |
			(hunks isNotEmpty and: [ each key first - hunks last last key last - 1 <= (2 * self contextSize) ])
				ifTrue: [ hunks last add: each ]
				ifFalse: [ hunks add: (OrderedCollection with: each) ] ].
	^ hunks
]

{ #category : 'private' }
TOMLDiff >> lastPositionOf: line [

	^ line < lineStarts size
		  ifTrue: [ (lineStarts at: line + 1) - 1 ]
		  ifFalse: [ source size ]
]

{ #category : 'private' }
TOMLDiff >> lineAt: position [

	^ lineStarts findBinaryIndex: [ :start | position - start ] do: [ :found | found ] ifNone: [ :low :high | low ]
]

{ #category : 'private' }
TOMLDiff >> linesIn: aString [
	"Keep the line feed of each line."

	| lines start stop |
	lines := OrderedCollection new.
	start := 1.
	[ start <= aString size ] whileTrue: [
			stop := aString indexOf: Character lf startingAt: start ifAbsent: [ aString size ].
			lines add: (aString copyFrom: start to: stop).
			start := stop + 1 ].
	^ lines
]

{ #category : 'initialization' }
TOMLDiff >> source: aString replacements: associations [

	source := aString.
	replacements := associations
]

{ #category : 'accessing' }
TOMLDiff >> textFor: name [

	| hunks |
	replacements ifEmpty: [ ^ '' ].
	lineStarts := self findLineStarts.
	blocks := self findBlocks.
	hunks := self groupBlocks.
	shift := 0.
	^ String streamContents: [ :stream |
			  out := stream.
			  self
				  writeHeader: '--- a/' name: name;
				  writeHeader: '+++ b/' name: name.
			  hunks do: [ :each | self writeHunk: each ] ]
]

{ #category : 'private' }
TOMLDiff >> textFrom: first to: last with: changes [

	^ String streamContents: [ :stream |
			  | next |
			  next := first.
			  changes do: [ :each |
					  stream
						  nextPutAll: (source copyFrom: next to: each key first - 1);
						  nextPutAll: each value.
					  next := each key last + 1 ].
			  stream nextPutAll: (source copyFrom: next to: last) ]
]

{ #category : 'writing' }
TOMLDiff >> writeCount: count from: line [
	"An empty side names the line before it."

	out
		print: (count = 0
				 ifTrue: [ line - 1 ]
				 ifFalse: [ line ]);
		nextPut: $,;
		print: count
]

{ #category : 'writing' }
TOMLDiff >> writeHeader: prefix name: name [
	"Like git, end a name that has a space with a tab. Without it, patch takes the text before the space as the name."

	out
		nextPutAll: prefix;
		nextPutAll: name.
	(name includes: Character space) ifTrue: [ out tab ].
	out lf
]

{ #category : 'writing' }
TOMLDiff >> writeHunk: hunk [

	| first last added next |
	first := hunk first key first - self contextSize max: 1.
	last := hunk last key last + self contextSize min: lineStarts size.
	added := hunk sumNumbers: [ :each | each value size - each key size ].
	out nextPutAll: '@@ -'.
	self writeCount: last - first + 1 from: first.
	out nextPutAll: ' +'.
	self writeCount: last - first + 1 + added from: first + shift.
	out
		nextPutAll: ' @@';
		lf.
	shift := shift + added.
	next := first.
	hunk do: [ :each |
			self writeSourceFrom: next to: each key first - 1 mark: Character space.
			self writeSourceFrom: each key first to: each key last mark: $-.
			each value do: [ :line | self writeLine: line mark: $+ ].
			next := each key last + 1 ].
	self writeSourceFrom: next to: last mark: Character space
]

{ #category : 'writing' }
TOMLDiff >> writeLine: line mark: character [

	out
		nextPut: character;
		nextPutAll: line.
	line last = Character lf ifFalse: [
			out
				lf;
				nextPutAll: '\ No newline at end of file';
				lf ]
]

{ #category : 'writing' }
TOMLDiff >> writeSourceFrom: first to: last mark: character [

	first to: last do: [ :line |
	self writeLine: (source copyFrom: (lineStarts at: line) to: (self lastPositionOf: line)) mark: character ]
]
