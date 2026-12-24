"
I edit a random document like a tool does, then format the part around the edit. The same seed gives the same change.

change := TOMLRandomChange seed: 42.
change preview diffFor: 'random.toml'.

I insert, replace, remove or rename one key of one table. A rename is an insertion and a removal. Then I select this table, an interval of the text or the whole document. Half of the changes use the default style, the others use random options.
"
Class {
	#name : 'TOMLRandomChange',
	#superclass : 'Object',
	#instVars : [
		'random',
		'document',
		'path',
		'edit',
		'selection',
		'formatter'
	],
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'instance creation' }
TOMLRandomChange class >> seed: anInteger [

	^ self new
		  seed: anInteger;
		  yourself
]

{ #category : 'choosing' }
TOMLRandomChange >> chooseKey [
	"Answer a key with a value that is not a table, or nil."

	| table keys |
	table := document at: path.
	keys := table keys reject: [ :key | (self stepsIn: (Dictionary with: key -> (table at: key))) isNotEmpty ].
	^ keys ifNotEmpty: [ self oneOf: keys asArray ] ifEmpty: [ nil ]
]

{ #category : 'choosing' }
TOMLRandomChange >> choosePath [
	"Walk down from the root and stop at a random depth."

	| keys table |
	keys := #(  ).
	table := document at: keys.
	[
		| next |
		next := self stepsIn: table.
		next isEmpty or: [ (random nextInteger: 4) = 1 ] ] whileFalse: [
			| step |
			step := self oneOf: (self stepsIn: table).
			keys := keys , step.
			table := document at: keys ].
	^ keys
]

{ #category : 'choosing' }
TOMLRandomChange >> chooseStyle [

	(random nextInteger: 2) = 1 ifTrue: [ ^ self ].
	TOMLFormatStyle booleanOptions keys sorted do: [ :name | formatter style at: name put: (self oneOf: #( 'true' 'false' )) ].
	formatter style
		at: 'column_width' put: (self oneOf: #( '0' '20' '40' '80' '200' ));
		at: 'allowed_blank_lines' put: (self oneOf: #( '0' '1' '2' '5' ));
		at: 'indent_string' put: (self oneOf: {
						 '  '.
						 '    '.
						 String tab.
						 '' })
]

{ #category : 'accessing' }
TOMLRandomChange >> document [

	^ document
]

{ #category : 'accessing' }
TOMLRandomChange >> edit [

	^ edit
]

{ #category : 'testing' }
TOMLRandomChange >> hasTable [

	^ [
		  document at: path.
		  true ]
		  on: KeyNotFound
		  do: [ false ]
]

{ #category : 'editing' }
TOMLRandomChange >> insert [

	document at: path , #( 'inserted' ) put: self newValue
]

{ #category : 'choosing' }
TOMLRandomChange >> newValue [

	^ self oneOf: {
			  1.
			  'same'.
			  '# [text]'.
			  #( 3 1 2 1 ).
			  (1 to: 40) asArray.
			  true }
]

{ #category : 'choosing' }
TOMLRandomChange >> oneOf: aCollection [

	^ aCollection at: (random nextInteger: aCollection size)
]

{ #category : 'accessing' }
TOMLRandomChange >> path [

	^ path
]

{ #category : 'formatting' }
TOMLRandomChange >> preview [
	"Answer the preview for the edited document. Call me once: an interval is random."

	| first text |
	text := document contents.
	selection = #table ifTrue: [ ^ formatter previewDocument: document at: path ].
	(selection = #document or: [ text isEmpty ]) ifTrue: [ ^ formatter preview: text ].
	first := random nextInteger: text size.
	^ formatter preview: text from: first to: (first + (random nextInteger: 60) min: text size)
]

{ #category : 'formatting' }
TOMLRandomChange >> previewAgain: aPreview [
	"Select the same part of the result. An interval can be empty now: then nothing is left to format."

	selection = #table ifTrue: [ ^ formatter preview: aPreview contents at: path ].
	selection = #document ifTrue: [ ^ formatter preview: aPreview contents ].
	aPreview resultRange ifEmpty: [ ^ TOMLFormatPreview source: aPreview contents range: aPreview resultRange replacements: #(  ) ].
	^ formatter preview: aPreview contents from: aPreview resultRange first to: aPreview resultRange last
]

{ #category : 'editing' }
TOMLRandomChange >> remove [
	"Without its last dotted key, a table does not exist any more. Then format its parent."

	self chooseKey ifNil: [ ^ self insert ] ifNotNil: [ :key | document remove: path , { key } ].
	[ self hasTable ] whileFalse: [ path := path allButLast ]
]

{ #category : 'editing' }
TOMLRandomChange >> rename [
	"Insert first: a table with only one dotted key would disappear."

	self chooseKey ifNil: [ ^ self insert ] ifNotNil: [ :key |
			document at: path , #( 'renamed' ) put: (document at: path , { key }).
			document remove: path , { key } ]
]

{ #category : 'editing' }
TOMLRandomChange >> replace [

	self chooseKey ifNil: [ ^ self insert ] ifNotNil: [ :key | document at: path , { key } put: self newValue ]
]

{ #category : 'initialization' }
TOMLRandomChange >> seed: anInteger [

	random := Random seed: anInteger.
	document := TOMLDocument fromString: (TOMLRandomDocument seed: anInteger) contents.
	path := self choosePath.
	edit := self oneOf: #( insert replace remove rename ).
	self perform: edit.
	selection := self oneOf: #( table table interval document ).
	formatter := TOMLFormatter new.
	self chooseStyle
]

{ #category : 'accessing' }
TOMLRandomChange >> selection [

	^ selection
]

{ #category : 'choosing' }
TOMLRandomChange >> stepsIn: aDictionary [
	"Answer the paths to the tables in this table, also those in an array of tables."

	| steps |
	steps := OrderedCollection new.
	aDictionary keysAndValuesDo: [ :key :value |
			value isDictionary ifTrue: [ steps add: { key } ].
			(value isArray and: [ value isNotEmpty and: [ value allSatisfy: #isDictionary ] ]) ifTrue: [
					steps add: {
							key.
							(random nextInteger: value size) } ] ].
	^ steps
]
