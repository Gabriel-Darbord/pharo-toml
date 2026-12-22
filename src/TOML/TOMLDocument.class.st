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

{ #category : 'editing' }
TOMLDocument >> add: path value: value [

	self withScopeOf: path do: [ :scope :keys |
			((inlineTables includesKey: scope) not and: [ value isDictionary or: [ TOMLWriter isTableArray: value ] ])
				ifTrue: [ self appendTable: value at: path ]
				ifFalse: [ self insertAssignment: (self assignmentFor: keys value: value at: path) in: scope ] ]
]

{ #category : 'editing' }
TOMLDocument >> appendTable: value at: path [

	| text |
	text := self section: value at: path.
	self insertLine: (self localLines: text allButLast) after: (self sectionEndFor: path)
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
	path last isInteger
		ifTrue: [ self putTable: value in: parent at: path ]
		ifFalse: [ self putKey: path in: parent value: value ].
	^ value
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

{ #category : 'private' }
TOMLDocument >> editCopy: block [
	"Publish a multi-step edit only after the entire result parses."

	| copy |
	copy := self class fromString: source.
	block value: copy.
	self read: copy contents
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
TOMLDocument >> insert: text after: offset [

	self replace: (offset + 1 to: offset) with: text
]

{ #category : 'private' }
TOMLDocument >> insertAssignment: assignment in: scope [

	inlineTables
		at: scope
		ifPresent: [ :offset | ^ self insert: assignment , (scope ifEmpty: [ '' ] ifNotEmpty: [ ', ' ]) after: offset ].
	self insertLine: assignment after: (scope == root
			 ifTrue: [ self firstCharacter - 1 ]
			 ifFalse: [ (headers at: scope) last ])
]

{ #category : 'private' }
TOMLDocument >> insertLine: text after: offset [

	| separator |
	separator := (offset >= self firstCharacter and: [ (source at: offset) ~= Character lf ])
		             ifTrue: [ self newline ]
		             ifFalse: [ '' ].
	self
		insert: (String streamContents: [ :out |
					 out
						 nextPutAll: separator;
						 nextPutAll: text;
						 nextPutAll: self newline ])
		after: offset
]

{ #category : 'testing' }
TOMLDocument >> isSectionArray: value [

	^ (TOMLWriter isTableArray: value) and: [ headers includesKey: value first ]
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
TOMLDocument >> localLines: text [

	^ text copyReplaceAll: String lf with: self newline
]

{ #category : 'private' }
TOMLDocument >> newline [

	^ (source includes: Character cr)
		  ifTrue: [ String crlf ]
		  ifFalse: [ String lf ]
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
	(self field: path last in: parent) ifNotNil: [ :field |
		^ self replace: field valueRange with: (TOMLWriter valueString: value at: path) ].
	previous := parent at: path last ifAbsent: [ ^ self add: path value: value ].
	((headers includesKey: previous) and: [ value isDictionary ]) ifTrue: [ ^ self updateTableAt: path with: value ].
	((self isSectionArray: previous) and: [ TOMLWriter isTableArray: value ]) ifTrue: [ ^ self updateArrayAt: path with: value ].
	self editCopy: [ :copy |
			copy
				remove: path;
				add: path value: value ]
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

	| parent ranges |
	parent := self parentFor: path.
	ranges := OrderedCollection new.
	self collect: path last in: parent into: ranges.
	self removeRanges: ranges
]

{ #category : 'private' }
TOMLDocument >> removeRanges: ranges [

	| next |
	next := 1.
	ranges sort: [ :a :b | a first < b first ].
	self update: (String streamContents: [ :out |
				 ranges do: [ :range |
						 out nextPutAll: (source copyFrom: next to: range first - 1).

						 next := range last + 1 ].
				 out nextPutAll: (source copyFrom: next to: source size) ])
]

{ #category : 'private' }
TOMLDocument >> replace: range with: text [

	self update: (source copyReplaceFrom: range first to: range last with: text)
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

{ #category : 'private' }
TOMLDocument >> update: text [
	"Rebuild all positions after each edit. Restore the old index on failure."

	| old |
	old := source.
	[ self read: text ]
		on: TOMLParseError
		do: [ :error |
				self read: old.
				error pass ]
]

{ #category : 'editing' }
TOMLDocument >> updateArrayAt: path with: tables [

	| oldSize |
	oldSize := (self resolve: path) size.
	self editCopy: [ :copy |
			oldSize to: tables size + 1 by: -1 do: [ :i | copy remove: (path copyWith: i) ].
			tables doWithIndex: [ :table :index | copy at: (path copyWith: index) put: table ] ]
]

{ #category : 'editing' }
TOMLDocument >> updateTableAt: path with: table [
	"Validate even cyclic input before walking it. Keep assignments and their comments in place."

	| previous |
	TOMLWriter valueString: table at: path.
	previous := self resolve: path.
	self editCopy: [ :copy |
			previous keysDo: [ :key | (table includesKey: key) ifFalse: [ copy remove: (path copyWith: key) ] ].
			table keysAndValuesDo: [ :key :value | copy at: (path copyWith: key) put: value ] ]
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
