"
I write valid TOML 1.1 documents with an untidy layout: mixed line endings, tabs, blank lines, comments that contain brackets, repeated values, strings on several lines, nested collections and arrays of tables. The same seed gives the same document.

(TOMLRandomDocument seed: 42) contents.

Send beTaploCompatible to leave out what Taplo 0.10.0 cannot read, loses or lays out in another way: a byte order mark, line breaks in inline tables, and line breaks before a comma.
"
Class {
	#name : 'TOMLRandomDocument',
	#superclass : 'Object',
	#instVars : [
		'random',
		'out',
		'newlines',
		'extended',
		'keyCount'
	],
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'instance creation' }
TOMLRandomDocument class >> seed: anInteger [

	^ self new
		  random: (Random seed: anInteger);
		  yourself
]

{ #category : 'initialization' }
TOMLRandomDocument >> beTaploCompatible [

	extended := false
]

{ #category : 'tokens' }
TOMLRandomDocument >> commentText [

	^ self oneOf: {
			  '# note'.
			  '#tight'.
			  '# [not.a.table]'.
			  '# a = [1, 2] }'.
			  '# ]'.
			  ('# "' , self nonASCIIText).
			  '#'.
			  ('#' , String tab , 'tab') }
]

{ #category : 'writing' }
TOMLRandomDocument >> contents [

	newlines := self oneOf: {
			            { String lf }.
			            { String lf }.
			            { String crlf }.
			            {
				            String lf.
				            String crlf } }.
	^ String streamContents: [ :stream |
			  out := stream.
			  (extended and: [ self oneIn: 20 ]) ifTrue: [ out nextPut: (Character value: 16rFEFF) ].
			  self writeEntries.
			  (random nextInteger: 5) - 1 timesRepeat: [ self writeTable ].
			  (self oneIn: 4) ifTrue: [ self writeComment ] ]
]

{ #category : 'initialization' }
TOMLRandomDocument >> initialize [

	super initialize.
	extended := true.
	keyCount := 0
]

{ #category : 'tokens' }
TOMLRandomDocument >> multilineValue [

	^ (self oneOf: #( '"""{1}  # not a comment{1}{1}	]  {1}"""' '''''''a = [1,{1}  2]''''''' '"""one \\{1}   two""""' )) format:
		  { (self oneOf: newlines) }
]

{ #category : 'tokens' }
TOMLRandomDocument >> newKey [

	| name |
	keyCount := keyCount + 1.
	name := (self oneOf: #( 'k' 'name' 'a_long_key' 'x-y' )) , keyCount printString.
	^ (self oneOf: #( '{1}' '{1}' '{1}' '"{1} [#]"' '''{1}={2}''' '{1}.sub' '{1} . "q.r"' )) format: {
			  name.
			  self nonASCIIText }
]

{ #category : 'tokens' }
TOMLRandomDocument >> nonASCIIText [

	^ String with: (Character value: 16rE9) with: (Character value: 16r6F22) with: (Character value: 16r5B57)
]

{ #category : 'choosing' }
TOMLRandomDocument >> oneIn: anInteger [

	^ (random nextInteger: anInteger) = 1
]

{ #category : 'choosing' }
TOMLRandomDocument >> oneOf: aCollection [

	^ aCollection at: (random nextInteger: aCollection size)
]

{ #category : 'tokens' }
TOMLRandomDocument >> plainValue [

	(self oneIn: 15) ifTrue: [ ^ '"' , self nonASCIIText , '"' ].
	^ self oneOf:
		  #( '1' '1' '+1_000' '0xDEAD' '1e3' '-0.0' 'inf' 'nan' 'true' 'false' '1979-05-27T07:32:00Z' '1979-05-27' '07:32:00' '"same"'
		     '"same"' '""' '''lit#eral]''' '"a \" # [b"' '"a longer text that takes room"' )
]

{ #category : 'initialization' }
TOMLRandomDocument >> random: aRandom [

	random := aRandom
]

{ #category : 'values' }
TOMLRandomDocument >> writeArrayAt: depth [

	self
		writeItems: [ self writeValueAt: depth ]
		open: $[
		close: $]
		gap: [ self writeGap ]
]

{ #category : 'layout' }
TOMLRandomDocument >> writeBlankLines [

	(self oneIn: 3) ifTrue: [ (random nextInteger: 5) timesRepeat: [ self writeLineEnd ] ]
]

{ #category : 'layout' }
TOMLRandomDocument >> writeComment [

	self writeSpace.
	out nextPutAll: self commentText
]

{ #category : 'layout' }
TOMLRandomDocument >> writeEndOfLine [

	(self oneIn: 3) ifTrue: [ self writeComment ].
	self writeLineEnd
]

{ #category : 'writing' }
TOMLRandomDocument >> writeEntries [

	(random nextInteger: 7) - 1 timesRepeat: [
			self writeBlankLines.
			(self oneIn: 5) ifTrue: [
					self writeComment.
					self writeLineEnd ].
			self writeSpace.
			self writeEntryAt: 0.
			self writeEndOfLine ]
]

{ #category : 'writing' }
TOMLRandomDocument >> writeEntryAt: depth [

	out nextPutAll: self newKey.
	self writeSpace.
	out nextPut: $=.
	self writeSpace.
	self writeValueAt: depth
]

{ #category : 'layout' }
TOMLRandomDocument >> writeGap [
	"Write what can stand between two tokens of an array."

	self writeSpace.
	(self oneIn: 3) ifFalse: [ ^ self ].
	(random nextInteger: 3) timesRepeat: [
			(self oneIn: 3) ifTrue: [ self writeComment ].
			self writeLineEnd ].
	self writeSpace
]

{ #category : 'layout' }
TOMLRandomDocument >> writeGapBeforeComma [

	extended
		ifTrue: [ self writeGap ]
		ifFalse: [ self writeSpace ]
]

{ #category : 'writing' }
TOMLRandomDocument >> writeHeader: header [

	self writeBlankLines.
	(self oneIn: 4) ifTrue: [
			self writeComment.
			self writeLineEnd ].
	self writeSpace.
	out nextPutAll: header.
	self writeEndOfLine.
	self writeEntries
]

{ #category : 'values' }
TOMLRandomDocument >> writeInlineTableAt: depth [

	self
		writeItems: [ self writeEntryAt: depth ]
		open: ${
		close: $}
		gap: [
				extended
					ifTrue: [ self writeGap ]
					ifFalse: [ self writeSpace ] ]
]

{ #category : 'values' }
TOMLRandomDocument >> writeItems: itemBlock open: open close: close gap: gapBlock [

	| count |
	count := (random nextInteger: (self oneOf: #( 1 4 9 ))) - 1.
	out nextPut: open.
	gapBlock value.
	1 to: count do: [ :i |
			itemBlock value.
			(i < count or: [ (open = $[ or: [ extended ]) and: [ self oneIn: 3 ] ]) ifTrue: [
					self writeGapBeforeComma.
					out nextPut: $, ].
			gapBlock value ].
	out nextPut: close
]

{ #category : 'layout' }
TOMLRandomDocument >> writeLineEnd [

	self writeSpace.
	out nextPutAll: (self oneOf: newlines)
]

{ #category : 'layout' }
TOMLRandomDocument >> writeSpace [

	out nextPutAll: (self oneOf: {
				 ''.
				 ' '.
				 ' '.
				 '  '.
				 String tab.
				 '     ' })
]

{ #category : 'writing' }
TOMLRandomDocument >> writeTable [

	| key |
	keyCount := keyCount + 1.
	key := 't' , keyCount printString.
	(self oneIn: 3) ifTrue: [ ^ self writeTablesNamed: key ].
	self writeHeader: ((self oneOf: #( '[{1}]' '[{1}.inner]' '["{1}" . inner]' )) format: { key }).
	(self oneIn: 3) ifTrue: [ self writeHeader: ('[ {1}.leaf.inner ]' format: { key }) ]
]

{ #category : 'writing' }
TOMLRandomDocument >> writeTablesNamed: key [

	(random nextInteger: 3) timesRepeat: [
			self writeHeader: ('[[{1}]]' format: { key }).
			(self oneIn: 3) ifTrue: [ self writeHeader: ('[{1}.child]' format: { key }) ] ]
]

{ #category : 'values' }
TOMLRandomDocument >> writeValueAt: depth [

	(depth < 4 and: [ self oneIn: 3 ]) ifTrue: [
			^ (self oneIn: 3)
				  ifTrue: [ self writeInlineTableAt: depth + 1 ]
				  ifFalse: [ self writeArrayAt: depth + 1 ] ].
	out nextPutAll: ((self oneIn: 12)
			 ifTrue: [ self multilineValue ]
			 ifFalse: [ self plainValue ])
]
