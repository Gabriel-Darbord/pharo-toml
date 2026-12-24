"
I check the options read from text.

TOMLFormatStyleTest suite run.
"
Class {
	#name : 'TOMLFormatStyleTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'private' }
TOMLFormatStyleTest >> assertRefused: aBlock because: aString [

	self
		should: aBlock
		raise: TOMLFormatError
		whoseDescriptionIncludes: aString
		description: aString
]

{ #category : 'tests' }
TOMLFormatStyleTest >> testBooleanOptions [

	| style |
	style := TOMLFormatStyle new.
	TOMLFormatStyle booleanOptions keysAndValuesDo: [ :name :setter |
			style at: name put: 'true'.
			self assert: (style perform: setter allButLast asSymbol).
			style at: name put: 'false'.
			self deny: (style perform: setter allButLast asSymbol) ]
]

{ #category : 'tests' }
TOMLFormatStyleTest >> testOtherOptions [

	| style |
	style := TOMLFormatStyle new.
	style
		at: 'column_width' put: '100';
		at: 'allowed_blank_lines' put: '0';
		at: 'indent_string' put: String tab;
		at: 'crlf' put: 'true'.
	self assert: style columnWidth equals: 100.
	self assert: style allowedBlankLines equals: 0.
	self assert: style indentString equals: String tab.
	self assert: style lineEnding equals: #crlf.
	style at: 'line_ending' put: 'auto'.
	self assert: style lineEnding equals: #auto
]

{ #category : 'tests' }
TOMLFormatStyleTest >> testReorderingIsRefused [

	#( 'reorder_keys' 'reorder_arrays' 'reorder_inline_tables' ) do: [ :name |
			self assertRefused: [ TOMLFormatStyle new at: name put: 'true' ] because: 'keeps the order'.
			TOMLFormatStyle new at: name put: 'false' ]
]

{ #category : 'tests' }
TOMLFormatStyleTest >> testWrongOptions [

	| style |
	style := TOMLFormatStyle new.
	self assertRefused: [ style at: 'colour' put: 'true' ] because: 'Unknown option colour'.
	self assertRefused: [ style at: 'align_entries' put: 'yes' ] because: 'true or false'.
	self assertRefused: [ style at: 'column_width' put: '-1' ] because: 'whole number'.
	self assertRefused: [ style at: 'column_width' put: '' ] because: 'whole number'.
	self assertRefused: [ style at: 'indent_string' put: '#' ] because: 'spaces and tabs'.
	self assertRefused: [ style at: 'line_ending' put: 'cr' ] because: 'auto, lf or crlf'.
	self assertRefused: [ style columnWidth: -1 ] because: 'positive'
]
