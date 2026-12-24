"
Keep original text and index its definitions by table identity.

(TOMLDocument fromString: 'port = 80') at: #('port') put: 8080; contents.
"
Class {
	#name : 'TOMLDocument',
	#superclass : 'Object',
	#instVars : [
		'source',
		'root',
		'fields',
		'headers',
		'inlineTables',
		'edits'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'opening' }
TOMLDocument class >> fromString: text [

	^ self new read: text copy
]

{ #category : 'opening' }
TOMLDocument class >> fromUTF8: bytes [

	^ self fromString: (TOMLReader decodeUTF8: bytes)
]

{ #category : 'opening' }
TOMLDocument class >> on: fileReference [

	^ self fromUTF8: (fileReference binaryReadStreamDo: [ :in | in upToEnd ])
]

{ #category : 'editing' }
TOMLDocument >> add: path value: value [

	self withScopeOf: path do: [ :scope :keys |
			((inlineTables includesKey: scope) not and: [ value isDictionary or: [ TOMLWriter isTableArray: value ] ])
				ifTrue: [ self appendTable: value at: path ]
				ifFalse: [ self insertAssignment: (self assignmentFor: keys value: value at: path) in: scope ] ]
]

{ #category : 'editing' }
TOMLDocument >> appendTable: value at: path [

	edits insertSection: (self section: value at: path) after: (self sectionEndFor: path)
]

{ #category : 'formatting' }
TOMLDocument >> apply: aPreview [
	"Refuse a preview made from other contents."

	self applyAll: { aPreview }
]

{ #category : 'formatting' }
TOMLDocument >> applyAll: previews [
	"Apply previews made from the current contents, in one step."

	| joined |
	joined := TOMLFormatPreview join: previews on: source.
	joined isClean ifFalse: [ self reparse: joined contents ]
]

{ #category : 'private' }
TOMLDocument >> assignmentFor: keys value: value at: path [

	^ String streamContents: [ :out |
			  keys do: [ :key | out nextPutAll: (TOMLWriter keyString: key) ] separatedBy: [ out nextPut: $. ].
			  out nextPutAll: ' = '.
			  TOMLWriter new
				  on: out;
				  writeValue: value at: path ]
]

{ #category : 'accessing' }
TOMLDocument >> at: path [

	^ self copyValue: (self resolve: path)
]

{ #category : 'accessing' }
TOMLDocument >> at: path put: value [

	| parent |
	parent := self parentFor: path.
	self edit: [
			path last isInteger
				ifTrue: [ self putTable: value in: parent at: path ]
				ifFalse: [ self putKey: path in: parent value: value ] ].
	^ value
]

{ #category : 'testing' }
TOMLDocument >> canUpdateTable: previous with: value [
	"An implicit table would disappear if we only removed its last key."

	(previous isDictionary and: [ value isDictionary ]) ifFalse: [ ^ false ].
	^ value isNotEmpty or: [ (headers includesKey: previous) or: [ inlineTables includesKey: previous ] ]
]

{ #category : 'private' }
TOMLDocument >> collect: key in: parent into: ranges [

	| value |
	value := parent at: key.
	(self field: key in: parent) ifNotNil: [ :field |
			ranges addAll: (field removalRangesIn: self).
			^ self ].
	value isDictionary
		ifTrue: [ self collectTable: value into: ranges ]
		ifFalse: [ value do: [ :table | self collectTable: table into: ranges ] ]
]

{ #category : 'private' }
TOMLDocument >> collectTable: table into: ranges [

	headers at: table ifPresent: [ :range | ranges add: range ].
	table keysDo: [ :key | self collect: key in: table into: ranges ]
]

{ #category : 'accessing' }
TOMLDocument >> contents [

	^ source copy
]

{ #category : 'private' }
TOMLDocument >> copyValue: value [
	"Only the tables, arrays and strings in a parsed tree contain mutable data."

	value isDictionary ifTrue: [
			| result |
			result := value copyEmpty.
			value keysAndValuesDo: [ :key :each | result at: key copy put: (self copyValue: each) ].
			^ result ].
	(value isCollection and: [ value isString not ]) ifTrue: [ ^ value collect: [ :each | self copyValue: each ] ].
	^ value copy
]

{ #category : 'ranges' }
TOMLDocument >> dottedFieldsOf: table do: aBlock [

	table keysAndValuesDo: [ :key :value |
			(self field: key in: table)
				ifNotNil: aBlock
				ifNil: [ (value isDictionary and: [ (headers includesKey: value) not ]) ifTrue: [ self dottedFieldsOf: value do: aBlock ] ] ]
]

{ #category : 'ranges' }
TOMLDocument >> dottedLinesOf: table in: syntax [
	"Dotted keys define this table. Answer the lines from its first entry to its last one."

	| first last |
	first := source size + 1.
	last := 0.
	self dottedFieldsOf: table do: [ :field |
			first := first min: field valueRange first.
			last := last max: field valueRange last ].
	last = 0 ifTrue: [ TOMLFormatError signal: 'This table has no line of its own' ].
	^ syntax linesFrom: first to: last
]

{ #category : 'private' }
TOMLDocument >> edit: block [
	"Resolve every path against the same source. Discard the batch if any value is invalid."

	edits := TOMLSourceEdits new on: source.
	[
		block value.
		edits isEmpty ifFalse: [ self reparse: edits contents ] ] ensure: [ edits := nil ]
]

{ #category : 'private' }
TOMLDocument >> field: key in: table [

	^ (fields at: table ifAbsent: [ ^ nil ]) at: key ifAbsent: [ nil ]
]

{ #category : 'private' }
TOMLDocument >> firstCharacter [

	^ (source beginsWith: (Character value: 16rFEFF) asString)
		  ifTrue: [ 2 ]
		  ifFalse: [ 1 ]
]

{ #category : 'formatting' }
TOMLDocument >> format [
	"Change the layout of the whole document with the default style."

	self apply: (TOMLFormatter new preview: source)
]

{ #category : 'formatting' }
TOMLDocument >> formatAt: path [
	"Change the layout of one table with the default style. Every other line stays as it is."

	self apply: (TOMLFormatter new previewDocument: self at: path)
]

{ #category : 'indexing' }
TOMLDocument >> header: table from: first to: last [

	headers at: table put: (self linesFrom: first to: last)
]

{ #category : 'indexing' }
TOMLDocument >> inline: table after: offset [

	inlineTables at: table put: offset
]

{ #category : 'ranges' }
TOMLDocument >> inlineRangesFrom: first to: last [
	"Remove the following comma separately. A preceding comma can stay in TOML 1.1."

	| cursor |
	cursor := source readStream.
	cursor position: last.
	[
		cursor peek = $# ifTrue: [ cursor upTo: Character lf ].
		cursor peek isSeparator or: [ cursor peek = $# ] ] whileTrue: [ cursor peek isSeparator ifTrue: [ cursor next ] ].
	^ cursor peek = $,
		  ifTrue: [
				  {
					  (first to: last).
					  (cursor position + 1 to: cursor position + 1) } ]
		  ifFalse: [ { (first to: last) } ]
]

{ #category : 'private' }
TOMLDocument >> insertAssignment: assignment in: scope [

	inlineTables at: scope ifPresent: [ :offset | ^ edits insertInline: assignment after: offset in: scope ].
	edits insertAssignment: assignment after: (scope == root
			 ifTrue: [ self firstCharacter - 1 ]
			 ifFalse: [ (headers at: scope) last ])
]

{ #category : 'testing' }
TOMLDocument >> isSectionArray: value [

	^ (TOMLWriter isTableArray: value) and: [ headers includesKey: value first ]
]

{ #category : 'ranges' }
TOMLDocument >> linesAt: path in: syntax [
	"Answer the lines of a table or of an entry. A path into a value selects the whole entry."

	| value |
	path isEmpty ifTrue: [ ^ syntax rootSectionLines ifNil: [ syntax start to: syntax start - 1 ] ].
	value := self resolve: path.
	headers at: value ifPresent: [ :range | ^ syntax sectionLinesAt: range first ].
	path last isInteger ifTrue: [ ^ self linesAt: path allButLast in: syntax ].
	(self field: path last in: (self resolve: path allButLast)) ifNotNil: [ :field |
		^ syntax linesFrom: field valueRange first to: field valueRange last ].
	(self isSectionArray: value) ifTrue: [ TOMLFormatError signal: 'Add an index to select one table of this array' ].
	^ self dottedLinesOf: value in: syntax
]

{ #category : 'ranges' }
TOMLDocument >> linesFrom: first to: last [

	| start stop |
	start := first.
	[ start > self firstCharacter and: [ (source at: start - 1) ~= Character lf ] ] whileTrue: [ start := start - 1 ].
	stop := source indexOf: Character lf startingAt: last ifAbsent: [ source size ].
	^ start to: stop
]

{ #category : 'private' }
TOMLDocument >> parentFor: path [

	| parent |
	(path isString or: [ path isEmpty ]) ifTrue: [ self error: 'Expected a nonempty path' ].
	parent := self resolve: path allButLast.
	path last isInteger ifTrue: [
			(self isSectionArray: parent) ifFalse: [ self error: 'Expected an array of table sections' ].
			^ parent ].
	(parent isDictionary and: [ path last isString ]) ifFalse: [ self error: 'Expected a string key in a table' ].
	^ parent
]

{ #category : 'editing' }
TOMLDocument >> putKey: path in: parent value: value [

	| previous |
	previous := parent at: path last ifAbsent: [ ^ self add: path value: value ].
	(self canUpdateTable: previous with: value) ifTrue: [ ^ self updateTableAt: path with: value ].
	(self field: path last in: parent) ifNotNil: [ :field |
			^ self
				  replace: field
				  from: previous
				  to: value
				  at: path ].
	((self isSectionArray: previous) and: [ TOMLWriter isTableArray: value ]) ifTrue: [ ^ self updateArrayAt: path with: value ].
	self remove: path last in: parent.
	self add: path value: value
]

{ #category : 'editing' }
TOMLDocument >> putTable: value in: tables at: path [

	| index |
	index := path last.
	(index between: 1 and: tables size + 1) ifFalse: [ tables errorSubscriptBounds: index ].
	value isDictionary ifFalse: [ TOMLWriter new failAt: path reason: 'Expected a dictionary' ].
	index > tables size ifTrue: [ ^ self appendTable: value at: path ].
	self updateTableAt: path with: value
]

{ #category : 'indexing' }
TOMLDocument >> read: text [

	source := text.
	fields := IdentityDictionary new.
	headers := IdentityDictionary new.
	inlineTables := IdentityDictionary new.
	root := TOMLReader new
		        index: self;
		        parse: source
]

{ #category : 'indexing' }
TOMLDocument >> record: field for: key in: table [

	(fields at: table ifAbsentPut: [ Dictionary new ]) at: key put: field
]

{ #category : 'editing' }
TOMLDocument >> remove: path [

	| parent |
	parent := self parentFor: path.
	self edit: [ self remove: path last in: parent ]
]

{ #category : 'private' }
TOMLDocument >> remove: key in: parent [

	| ranges |
	ranges := OrderedCollection new.
	self collect: key in: parent into: ranges.
	ranges do: [ :range | edits replace: range with: '' ]
]

{ #category : 'private' }
TOMLDocument >> reparse: text [
	"Rebuild all positions after each edit. Restore the old index on failure."

	| old |
	old := source.
	[ self read: text ]
		on: TOMLParseError
		do: [ :error |
				self read: old.
				error pass ]
]

{ #category : 'private' }
TOMLDocument >> replace: field from: previous to: value at: path [
	"Compare TOML representations. Pharo equality can ignore number types, signed zero and time zone offsets."

	| text |
	previous == value ifTrue: [ ^ self ].
	text := TOMLWriter valueString: value at: path.
	text = (TOMLWriter valueString: previous) ifFalse: [ edits replace: field valueRange with: text ]
]

{ #category : 'private' }
TOMLDocument >> resolve: path [

	^ path inject: root into: [ :table :key | table at: key ]
]

{ #category : 'private' }
TOMLDocument >> section: value at: path [

	^ String streamContents: [ :stream |
			  TOMLWriter new
				  on: stream;
				  writeSection: value at: path ]
]

{ #category : 'ranges' }
TOMLDocument >> sectionEndFor: path [
	"Stay inside the selected parent even when a later array element follows."

	| index ranges anchor |
	index := path findLast: #isInteger.
	index = 0 ifTrue: [ ^ source size ].
	anchor := index = path size
		          ifTrue: [ (self resolve: path allButLast) last ]
		          ifFalse: [ self resolve: (path first: index) ].
	ranges := OrderedCollection new.
	self collectTable: anchor into: ranges.
	^ ranges max: #last
]

{ #category : 'editing' }
TOMLDocument >> updateArrayAt: path with: tables [

	| previous end |
	previous := self resolve: path.
	tables size + 1 to: previous size do: [ :index | self remove: index in: previous ].
	end := tables size > previous size ifTrue: [ self sectionEndFor: (path copyWith: previous size + 1) ].
	tables doWithIndex: [ :table :index |
			| elementPath |
			elementPath := path copyWith: index.
			index <= previous size
				ifTrue: [ self updateTableAt: elementPath with: table ]
				ifFalse: [ edits insertSection: (self section: table at: elementPath) after: end ] ]
]

{ #category : 'editing' }
TOMLDocument >> updateTableAt: path with: table [

	| previous |
	previous := self resolve: path.
	previous keysDo: [ :key | (table includesKey: key) ifFalse: [ self remove: key in: previous ] ].
	table keysAndValuesDo: [ :key :value |
			key isString ifFalse: [ TOMLWriter new failAt: path reason: 'Non-string key ' , key printString ].
			self putKey: (path copyWith: key) in: previous value: value ]
]

{ #category : 'accessing' }
TOMLDocument >> utf8Contents [

	^ source utf8Encoded
]

{ #category : 'private' }
TOMLDocument >> withScopeOf: path do: block [
	"Find the nearest enclosing section. A dotted parent may not have a header."

	| table scope keys |
	table := scope := root.
	keys := OrderedCollection new.
	path allButLastDo: [ :part |
			table := table ifNotNil: [ table at: part ifAbsent: [ nil ] ].
			keys add: part.
			((headers includesKey: table) or: [ inlineTables includesKey: table ]) ifTrue: [
					scope := table.
					keys removeAll ] ].
	keys add: path last.
	block value: scope value: keys
]

{ #category : 'writing' }
TOMLDocument >> writeTo: fileReference [

	| bytes handle |
	bytes := self utf8Contents.
	handle := fileReference openWritable: true.
	[
		bytes ifNotEmpty: [
				handle
					at: 1
					write: bytes
					startingAt: 1
					count: bytes size ].
		handle size > bytes size ifTrue: [ handle truncateTo: bytes size ] ] ensure: [ handle close ]
]
