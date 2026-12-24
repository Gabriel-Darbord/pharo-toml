"
The layout options of a TOMLFormatter. Names and defaults follow Taplo 0.10.0, except that the line ending follows the document. Every option changes white space, line breaks and trailing commas only. There is no option to sort keys or array values.

TOMLFormatStyle new columnWidth: 100; indentTables: true; yourself.
"
Class {
	#name : 'TOMLFormatStyle',
	#superclass : 'Object',
	#instVars : [
		'alignEntries',
		'alignComments',
		'alignSingleComments',
		'arrayTrailingComma',
		'arrayAutoExpand',
		'arrayAutoCollapse',
		'inlineTableExpand',
		'compactArrays',
		'compactInlineTables',
		'compactEntries',
		'columnWidth',
		'indentTables',
		'indentEntries',
		'indentString',
		'trailingNewline',
		'allowedBlankLines',
		'lineEnding'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'options' }
TOMLFormatStyle class >> booleanOptions [
	"Map the text names of the options that are true or false to their setters."

	^ {
		  ('align_entries' -> #alignEntries:).
		  ('align_comments' -> #alignComments:).
		  ('align_single_comments' -> #alignSingleComments:).
		  ('array_trailing_comma' -> #arrayTrailingComma:).
		  ('array_auto_expand' -> #arrayAutoExpand:).
		  ('array_auto_collapse' -> #arrayAutoCollapse:).
		  ('inline_table_expand' -> #inlineTableExpand:).
		  ('compact_arrays' -> #compactArrays:).
		  ('compact_inline_tables' -> #compactInlineTables:).
		  ('compact_entries' -> #compactEntries:).
		  ('indent_tables' -> #indentTables:).
		  ('indent_entries' -> #indentEntries:).
		  ('trailing_newline' -> #trailingNewline:) } asDictionary
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignComments [
	"Align the comments after adjacent entries and array items?"

	^ alignComments
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignComments: aBoolean [

	alignComments := aBoolean
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignEntries [
	"Align the equal signs of adjacent entries?"

	^ alignEntries
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignEntries: aBoolean [

	alignEntries := aBoolean
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignSingleComments [
	"Align a comment past the longest row of its group, even when no other row has a comment?"

	^ alignSingleComments
]

{ #category : 'alignment' }
TOMLFormatStyle >> alignSingleComments: aBoolean [

	alignSingleComments := aBoolean
]

{ #category : 'testing' }
TOMLFormatStyle >> aligns: count [
	"Align a group of rows with this number of comments?"

	^ alignComments and: [ count > 1 or: [ count = 1 and: [ alignSingleComments ] ] ]
]

{ #category : 'lines' }
TOMLFormatStyle >> allowedBlankLines [
	"The number of blank lines to keep between two items."

	^ allowedBlankLines
]

{ #category : 'lines' }
TOMLFormatStyle >> allowedBlankLines: anInteger [

	allowedBlankLines := self checkSize: anInteger
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayAutoCollapse [
	"Join the lines of a collection when it holds no comment?"

	^ arrayAutoCollapse
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayAutoCollapse: aBoolean [

	arrayAutoCollapse := aBoolean
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayAutoExpand [
	"Put each array item on its own line when a line of the entry is longer than the column width?"

	^ arrayAutoExpand
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayAutoExpand: aBoolean [

	arrayAutoExpand := aBoolean
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayTrailingComma [
	"Put a comma after the last item of a collection that spans several lines?"

	^ arrayTrailingComma
]

{ #category : 'collections' }
TOMLFormatStyle >> arrayTrailingComma: aBoolean [

	arrayTrailingComma := aBoolean
]

{ #category : 'text options' }
TOMLFormatStyle >> at: name put: text [
	"Set an option from text, such as column_width=100. The names are those of Taplo."

	(#( reorder_keys reorder_arrays reorder_inline_tables ) includes: name) ifTrue: [ ^ self refuseReordering: name with: text ].
	name = 'crlf' ifTrue: [
			^ self lineEnding: ((self booleanFrom: text for: name)
					   ifTrue: [ #crlf ]
					   ifFalse: [ #lf ]) ].
	name = 'line_ending' ifTrue: [ ^ self lineEnding: text ].
	name = 'indent_string' ifTrue: [ ^ self indentString: text ].
	name = 'column_width' ifTrue: [ ^ self columnWidth: (self integerFrom: text for: name) ].
	name = 'allowed_blank_lines' ifTrue: [ ^ self allowedBlankLines: (self integerFrom: text for: name) ].
	self
		perform: (self class booleanOptions at: name ifAbsent: [ TOMLFormatError signal: 'Unknown option ' , name ])
		with: (self booleanFrom: text for: name)
]

{ #category : 'private' }
TOMLFormatStyle >> booleanFrom: text for: name [

	text = 'true' ifTrue: [ ^ true ].
	text = 'false' ifTrue: [ ^ false ].
	TOMLFormatError signal: 'Expected true or false for ' , name
]

{ #category : 'private' }
TOMLFormatStyle >> checkSize: anInteger [

	^ (anInteger isInteger and: [ anInteger >= 0 ])
		  ifTrue: [ anInteger ]
		  ifFalse: [ TOMLFormatError signal: 'Expected a positive integer or zero' ]
]

{ #category : 'lines' }
TOMLFormatStyle >> columnWidth [
	"The longest line, in Unicode code points, before arrays expand. A tab counts as one."

	^ columnWidth
]

{ #category : 'lines' }
TOMLFormatStyle >> columnWidth: anInteger [

	columnWidth := self checkSize: anInteger
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactArrays [
	"Omit the spaces inside the brackets of an array on one line?"

	^ compactArrays
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactArrays: aBoolean [

	compactArrays := aBoolean
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactEntries [
	"Omit the spaces around the equal sign?"

	^ compactEntries
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactEntries: aBoolean [

	compactEntries := aBoolean
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactInlineTables [
	"Omit the spaces inside the braces of an inline table?"

	^ compactInlineTables
]

{ #category : 'spacing' }
TOMLFormatStyle >> compactInlineTables: aBoolean [

	compactInlineTables := aBoolean
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentEntries [
	"Indent the entries of a table under its header?"

	^ indentEntries
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentEntries: aBoolean [

	indentEntries := aBoolean
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentString [

	^ indentString
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentString: aString [

	(aString allSatisfy: [ :char | char = Character space or: [ char = Character tab ] ]) ifFalse: [
		TOMLFormatError signal: 'Indentation can only contain spaces and tabs' ].
	indentString := aString
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentTables [
	"Indent a table under the latest header that starts its path?"

	^ indentTables
]

{ #category : 'indentation' }
TOMLFormatStyle >> indentTables: aBoolean [

	indentTables := aBoolean
]

{ #category : 'initialization' }
TOMLFormatStyle >> initialize [

	super initialize.
	alignEntries := indentTables := indentEntries := compactEntries := compactInlineTables := false.
	alignComments := alignSingleComments := arrayTrailingComma := arrayAutoExpand := arrayAutoCollapse := inlineTableExpand := compactArrays := trailingNewline := true.
	columnWidth := 80.
	indentString := '  '.
	allowedBlankLines := 2.
	lineEnding := #auto
]

{ #category : 'collections' }
TOMLFormatStyle >> inlineTableExpand [
	"Expand the arrays inside an inline table too? The inline table itself never gets new lines."

	^ inlineTableExpand
]

{ #category : 'collections' }
TOMLFormatStyle >> inlineTableExpand: aBoolean [

	inlineTableExpand := aBoolean
]

{ #category : 'private' }
TOMLFormatStyle >> integerFrom: text for: name [

	^ (text isNotEmpty and: [ text allSatisfy: [ :char | char between: $0 and: $9 ] ])
		  ifTrue: [ text asInteger ]
		  ifFalse: [ TOMLFormatError signal: 'Expected a whole number for ' , name ]
]

{ #category : 'lines' }
TOMLFormatStyle >> lineEnding [
	"One of auto, lf and crlf. With auto, every line ends like the first one."

	^ lineEnding
]

{ #category : 'lines' }
TOMLFormatStyle >> lineEnding: aSymbol [

	(#( auto lf crlf ) includes: aSymbol) ifFalse: [ TOMLFormatError signal: 'Expected auto, lf or crlf as line ending' ].
	lineEnding := aSymbol asSymbol
]

{ #category : 'lines' }
TOMLFormatStyle >> newlineFor: aRootNode [

	lineEnding = #crlf ifTrue: [ ^ String crlf ].
	^ (lineEnding = #auto ifTrue: [ aRootNode newline ]) ifNil: [ String lf ]
]

{ #category : 'text options' }
TOMLFormatStyle >> refuseReordering: name with: text [

	(self booleanFrom: text for: name) ifTrue: [
		TOMLFormatError signal: name , ' is refused: this formatter keeps the order of keys and values' ]
]

{ #category : 'lines' }
TOMLFormatStyle >> trailingNewline [
	"End the document with a line break?"

	^ trailingNewline
]

{ #category : 'lines' }
TOMLFormatStyle >> trailingNewline: aBoolean [

	trailingNewline := aBoolean
]
