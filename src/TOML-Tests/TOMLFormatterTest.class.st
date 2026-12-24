"
I check the layout of whole documents where the tests of Taplo say nothing: line endings, TOML 1.1 syntax, comments around commas and the refusal of invalid input.

TOMLFormatterTest suite run.
"
Class {
	#name : 'TOMLFormatterTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'asserting' }
TOMLFormatterTest >> assert: inputLines gives: outputLines [

	self assert: inputLines gives: outputLines with: [ :style |  ]
]

{ #category : 'asserting' }
TOMLFormatterTest >> assert: inputLines gives: outputLines with: styleBlock [
	"The result ends with a line break. Formatting it again changes nothing."

	| formatter result |
	formatter := TOMLFormatter new.
	styleBlock value: formatter style.
	result := formatter format: (self lines: inputLines).
	self assert: result equals: (self lines: outputLines) , String lf.
	self assert: (formatter preview: result) isClean
]

{ #category : 'private' }
TOMLFormatterTest >> lines: strings [

	^ String lf join: strings
]

{ #category : 'private' }
TOMLFormatterTest >> printValuesIn: aString [
	"Not a number is not equal to itself. Compare text."

	^ TOMLWriter write: (TOMLReader parse: aString)
]

{ #category : 'tests' }
TOMLFormatterTest >> testArrayExpandsByWidth [

	self
		assert: #( 'k = [1, 2]' 'long = [1, [2]]' )
		gives: #( 'k = [1, 2]' 'long = [' '  1,' '  [' '    2,' '  ],' ']' )
		with: [ :style | style columnWidth: 10 ].
	self assert: #( 'k = [ 1, 2 ]' ) gives: #( 'k = [1, 2]' ) with: [ :style |
			style
				columnWidth: 1;
				arrayAutoExpand: false ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testBlankLines [
	"Like Taplo, count line breaks: a document can start with one blank line more."

	self assert: #( '' '' '' '' 'a=1' '' '' '' '' 'b=2' '  ' '' ) gives: #( '' '' '' 'a = 1' '' '' 'b = 2' ).
	self assert: #( 'a=1' '' 'b=2' ) gives: #( 'a = 1' 'b = 2' ) with: [ :style | style allowedBlankLines: 0 ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testByteOrderMark [

	| mark |
	mark := (Character value: 16rFEFF) asString.
	self assert: (TOMLFormatter new format: mark , 'a=1') equals: mark , 'a = 1' , String lf.
	self assert: (TOMLFormatter new formatUTF8: #[ 239 187 191 97 61 49 ]) equals: #[ 239 187 191 97 32 61 32 49 10 ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testCommentBytesStay [
	"Spaces at the end of a comment belong to the comment."

	self assert: #( 'a=1#x  ' '  #  y ' ) gives: #( 'a = 1 #x  ' '#  y ' )
]

{ #category : 'tests' }
TOMLFormatterTest >> testCommentsAroundCommas [
	"Taplo 0.10.0 loses the first of these comments."

	self assert: #( 'a=[1 # one' ', # two' '2]' ) gives: #( 'a = [' '  1, # one' '  # two' '  2,' ']' ).
	self assert: #( 'a=[1' ', # one' '2]' ) gives: #( 'a = [' '  1, # one' '  2,' ']' )
]

{ #category : 'tests' }
TOMLFormatterTest >> testCommentsStayInNestedCollections [

	self
		assert: #( 'a=[ # out' '[1, # ]' '[ ], # [' '],{b=[2 # }' ']}]# end' )
		gives: #( 'a = [ # out' '  [' '    1,  # ]' '    [], # [' '  ],' '  { b = [' '    2, # }' '  ] },' '] # end' )
]

{ #category : 'tests' }
TOMLFormatterTest >> testEmptyDocument [
	"Taplo writes one line break here. A document without items stays empty."

	self assert: (TOMLFormatter new format: '') equals: ''.
	self assert: (TOMLFormatter new format: String lf , '  ' , String lf) equals: ''
]

{ #category : 'tests' }
TOMLFormatterTest >> testEqualSignsInInlineTable [

	self
		assert: #( 't={a=1, # one' 'long=2' '}' )
		gives: #( 't = {' '  a    = 1, # one' '  long = 2,' '}' )
		with: [ :style | style alignEntries: true ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testGroupsJoinWithoutBlankLines [
	"Without blank lines, both entries are adjacent in the result. A second format must find nothing to align."

	| formatter once |
	formatter := TOMLFormatter new.
	formatter style
		at: 'allowed_blank_lines' put: '0';
		at: 'align_entries' put: 'true'.
	once := formatter format: 'a=1

long=2' withUnixLineEndings.
	self assert: once equals: 'a    = 1
long = 2
' withUnixLineEndings.
	self assert: (formatter format: once) equals: once
]

{ #category : 'tests' }
TOMLFormatterTest >> testInlineTableOnSeveralLines [

	self assert: #( 't={' 'a=1,' '  b=2' '}' ) gives: #( 't = { a = 1, b = 2 }' ).
	self
		assert: #( 't={' 'a=1,' '  b=2 }' )
		gives: #( 't = {' '  a = 1,' '  b = 2,' '}' )
		with: [ :style | style arrayAutoCollapse: false ].
	self assert: #( 't={a=1, # one' 'long=2 # two' '}' ) gives: #( 't = {' '  a = 1,    # one' '  long = 2, # two'
	   '}' )
]

{ #category : 'tests' }
TOMLFormatterTest >> testInlineTableStaysOnOneLine [
	"TOML 1.0 readers must still read the file."

	self
		assert: #( 't={a=1,b="a long text",c="another long text"}' )
		gives: #( 't = { a = 1, b = "a long text", c = "another long text" }' )
		with: [ :style | style columnWidth: 20 ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testInputStringIsNotShared [

	| input preview |
	input := 'a=1' copy.
	preview := TOMLFormatter new preview: input.
	input at: 1 put: $b.
	self assert: preview contents equals: 'a = 1' , String lf
]

{ #category : 'tests' }
TOMLFormatterTest >> testInvalidInputIsRefused [

	| error |
	error := [ TOMLFormatter new format: 'a = 1' , String lf , 'b = [1 2]' ]
		         on: TOMLParseError
		         do: [ :each | each ].
	self assert: error line equals: 2.
	self should: [ TOMLFormatter new formatUTF8: #[ 97 61 34 255 34 ] ] raise: TOMLParseError
]

{ #category : 'tests' }
TOMLFormatterTest >> testLineEndings [
	"The first line ending outside a string decides. A string keeps its own bytes."

	| line string formatter expected |
	line := String crlf.
	string := '"""{1}x{2}"""' format: {
			          String lf.
			          line }.
	formatter := TOMLFormatter new.
	#( auto lf ) with: {
			line.
			String lf } do: [ :option :ending |
			formatter style lineEnding: option.
			expected := 's = {1}{2}a = 1{2}b = 2{2}' format: {
					            string.
					            ending }.
			self assert: (formatter format: ('s={1}{2}a=1{3}b=2' format: {
						 string.
						 line.
						 String lf })) equals: expected ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testRandomDocuments [
	"The formatter compares tokens and comments itself. Check the values with the other reader."

	1 to: 150 do: [ :seed |
			| source result |
			source := (TOMLRandomDocument seed: seed) contents.
			result := TOMLFormatter new format: source.
			self assert: (self printValuesIn: result) equals: (self printValuesIn: source).
			self assert: (TOMLFormatter new preview: result) isClean ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testSpellingsStay [

	self
		assert: #( '"a\u0062"=0x0F' 'b=1_000' 'c=1979-05-27 07:32:00Z' 'd=''x''' 'e="\e"' 'f=+1.0' )
		gives: #( '"a\u0062" = 0x0F' 'b = 1_000' 'c = 1979-05-27 07:32:00Z' 'd = ''x''' 'e = "\e"' 'f = +1.0' )
]

{ #category : 'tests' }
TOMLFormatterTest >> testTabsIndent [

	self
		assert: #( '[t]' 'a=[1#c' ']' )
		gives: {
				'[t]'.
				(String tab , 'a = [').
				(String tab , String tab , '1, #c').
				(String tab , ']') }
		with: [ :style |
				style
					indentString: String tab;
					indentEntries: true ]
]

{ #category : 'tests' }
TOMLFormatterTest >> testWidthCountsCharacters [
	"One code point counts as one column, and so does a tab."

	| wide |
	wide := String new: 4 withAll: (Character value: 16r6F22).
	self assert: { ('k=["' , wide , '"]') } gives: { ('k = ["' , wide , '"]') } with: [ :style | style columnWidth: 12 ].
	self
		assert: { ('k=["' , wide , '"]') }
		gives: {
				'k = ['.
				('  "' , wide , '",').
				']' }
		with: [ :style | style columnWidth: 11 ].
	self assert: { ('k=''' , String tab , '''#c') } gives: { ('k = ''' , String tab , ''' #c') }
]
