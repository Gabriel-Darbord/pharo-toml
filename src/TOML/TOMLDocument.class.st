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
		'inlineTables'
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

{ #category : 'writing' }
TOMLDocument >> writeTo: fileReference [

	| bytes handle |
	bytes := self utf8Contents.
	handle := fileReference openWritable: true.
	[
		bytes ifNotEmpty: [
			handle at: 1 write: bytes startingAt: 1 count: bytes size ].
		handle size > bytes size ifTrue: [ handle truncateTo: bytes size ]
	] ensure: [ handle close ]
]

{ #category : 'accessing' }
TOMLDocument >> contents [

	^ source copy
]

{ #category : 'accessing' }
TOMLDocument >> utf8Contents [

	^ source utf8Encoded
]

{ #category : 'indexing' }
TOMLDocument >> read: text [

	source := text.
	fields := IdentityDictionary new.
	headers := IdentityDictionary new.
	inlineTables := IdentityDictionary new.
	root := TOMLReader new index: self; parse: source
]

{ #category : 'indexing' }
TOMLDocument >> record: key in: table from: first valueAt: valueIndex to: last inline: inline [

	(fields at: table ifAbsentPut: [ Dictionary new ])
		at: key put: (TOMLField new from: first valueAt: valueIndex to: last inline: inline)
]

{ #category : 'indexing' }
TOMLDocument >> header: table from: first to: last [

	headers at: table put: (self linesFrom: first to: last)
]

{ #category : 'indexing' }
TOMLDocument >> inline: table after: offset [

	inlineTables at: table put: offset
]

{ #category : 'private' }
TOMLDocument >> firstCharacter [

	^ (source beginsWith: (Character value: 16rFEFF) asString)
		  ifTrue: [ 2 ] ifFalse: [ 1 ]
]

{ #category : 'private' }
TOMLDocument >> newline [

	^ (source includes: Character cr) ifTrue: [ String crlf ] ifFalse: [ String lf ]
]

{ #category : 'ranges' }
TOMLDocument >> linesFrom: first to: last [

	| start stop |
	start := first.
	[ start > self firstCharacter and: [ (source at: start - 1) ~= Character lf ] ]
		whileTrue: [ start := start - 1 ].
	stop := source indexOf: Character lf startingAt: last ifAbsent: [ source size ].
	^ start to: stop
]

{ #category : 'ranges' }
TOMLDocument >> inlineRangesFrom: first to: last [

	"Remove the following comma separately. A preceding comma can stay in TOML 1.1."
	| cursor |
	cursor := source readStream.
	cursor position: last.
	[ cursor peek = $# ifTrue: [ cursor upTo: Character lf ].
	  cursor peek isSeparator or: [ cursor peek = $# ] ] whileTrue: [
		cursor peek isSeparator ifTrue: [ cursor next ] ].
	^ cursor peek = $,
		  ifTrue: [ { first to: last. cursor position + 1 to: cursor position + 1 } ]
		  ifFalse: [ { first to: last } ]
]

{ #category : 'accessing' }
TOMLDocument >> at: path [

	^ (self resolve: path) deepCopy
]

{ #category : 'private' }
TOMLDocument >> resolve: path [

	^ path inject: root into: [ :table :key | table at: key ]
]

{ #category : 'private' }
TOMLDocument >> field: key in: table [

	^ (fields at: table ifAbsent: [ ^ nil ]) at: key ifAbsent: [ nil ]
]

{ #category : 'private' }
TOMLDocument >> checkPath: path [

	(path isString or: [ path isEmpty or: [ path last isString not ] ])
		ifTrue: [ self error: 'Expected a path ending in a string key' ]
]

{ #category : 'editing' }
TOMLDocument >> at: path put: value [

	| parent field replacement |
	self checkPath: path.
	parent := self resolve: path allButLast.
	parent isDictionary ifFalse: [ self error: 'Expected a table' ].
	field := self field: path last in: parent.
	field ifNotNil: [
		replacement := TOMLWriter valueString: value.
		self replace: field valueRange with: replacement.
		^ value ].
	(value isDictionary and: [ path allSatisfy: #isString ]) ifTrue: [
		parent at: path last ifPresent: [ :previous |
			headers at: previous ifPresent: [ :header |
				self replaceTable: previous header: header at: path with: value.
				^ value ] ] ].
	(parent includesKey: path last)
		ifTrue: [
			| copy |
			copy := self class fromString: source.
			copy remove: path.
			copy add: path value: value.
			self read: copy contents ]
		ifFalse: [ self add: path value: value ].
	^ value
]

{ #category : 'editing' }
TOMLDocument >> add: path value: value [

	"Find the nearest enclosing section. A dotted parent may not have a header."
	| table scope keys assignment |
	table := scope := root.
	keys := OrderedCollection new.
	path allButLastDo: [ :part |
		table := table ifNotNil: [ table at: part ifAbsent: [ nil ] ].
		keys add: part.
		((headers includesKey: table) or: [ inlineTables includesKey: table ]) ifTrue: [
			scope := table.
			keys removeAll ] ].
	keys add: path last.
	(value isDictionary and: [
		(inlineTables includesKey: scope) not and: [ path allSatisfy: #isString ] ]) ifTrue: [
		^ self appendTable: value at: path ].
	assignment := ('.' join: (keys collect: [ :key | TOMLWriter keyString: key ])),
	              ' = ', (TOMLWriter valueString: value).
	inlineTables at: scope ifPresent: [ :offset |
		^ self insert: assignment, (scope ifEmpty: [ '' ] ifNotEmpty: [ ', ' ]) after: offset ].
	self insertLine: assignment after: (scope == root
		ifTrue: [ self firstCharacter - 1 ]
		ifFalse: [ (headers at: scope) last ])
]

{ #category : 'editing' }
TOMLDocument >> appendTable: value at: path [

	| text |
	text := self section: value at: path.
	self insertLine: (self localLines: text allButLast) after: source size
]

{ #category : 'private' }
TOMLDocument >> section: value at: path [

	^ String streamContents: [ :stream |
		  TOMLWriter new on: stream; writeSection: value at: path ]
]

{ #category : 'private' }
TOMLDocument >> replaceTable: previous header: header at: path with: value [

	"Keep the original header, including its spelling and any comment."
	| ranges body replacement |
	ranges := OrderedCollection new.
	self collectTable: previous into: ranges.
	body := (self section: value at: path) copyAfter: Character lf.
	replacement := source copyFrom: header first to: header last.
	(body notEmpty and: [ replacement last ~= Character lf ]) ifTrue: [
		replacement := replacement, self newline ].
	self replaceRanges: ranges at: header with: replacement, (self localLines: body)
]

{ #category : 'private' }
TOMLDocument >> localLines: text [

	^ text copyReplaceAll: String lf with: self newline
]

{ #category : 'private' }
TOMLDocument >> insertLine: text after: offset [

	| separator |
	separator := (offset >= self firstCharacter and: [ (source at: offset) ~= Character lf ])
		ifTrue: [ self newline ] ifFalse: [ '' ].
	self insert: separator, text, self newline after: offset
]

{ #category : 'private' }
TOMLDocument >> insert: text after: offset [

	self replace: (offset + 1 to: offset) with: text
]

{ #category : 'private' }
TOMLDocument >> replace: range with: text [

	self update: (source copyReplaceFrom: range first to: range last with: text)
]

{ #category : 'private' }
TOMLDocument >> update: text [

	"Rebuild all positions after each edit. Restore the old index on failure."
	| old |
	old := source.
	[ self read: text ] on: TOMLParseError do: [ :error |
		self read: old.
		error pass ]
]

{ #category : 'editing' }
TOMLDocument >> remove: path [

	| parent ranges |
	self checkPath: path.
	parent := self resolve: path allButLast.
	ranges := OrderedCollection new.
	self collect: path last in: parent into: ranges.
	self replaceRanges: ranges at: nil with: ''
]

{ #category : 'private' }
TOMLDocument >> collect: key in: parent into: ranges [

	| value |
	value := parent at: key.
	(self field: key in: parent) ifNotNil: [ :field |
		^ ranges addAll: (field removalRangesIn: self) ].
	value isDictionary
		ifTrue: [ self collectTable: value into: ranges ]
		ifFalse: [ value do: [ :table | self collectTable: table into: ranges ] ]
]

{ #category : 'private' }
TOMLDocument >> collectTable: table into: ranges [

	headers at: table ifPresent: [ :range | ranges add: range ].
	table keysDo: [ :key | self collect: key in: table into: ranges ]
]

{ #category : 'private' }
TOMLDocument >> replaceRanges: ranges at: target with: replacement [

	| next |
	next := 1.
	ranges sort: [ :a :b | a first < b first ].
	self update: (String streamContents: [ :out |
		ranges do: [ :range |
			out nextPutAll: (source copyFrom: next to: range first - 1).
			range == target ifTrue: [ out nextPutAll: replacement ].
			next := range last + 1 ].
		out nextPutAll: (source copyFrom: next to: source size) ])
]
