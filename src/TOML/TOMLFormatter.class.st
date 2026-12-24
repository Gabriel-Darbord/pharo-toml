"
I change the layout of a TOML 1.1 document: spaces, line breaks and trailing commas. Keys, values, comments and their order stay as they are.

TOMLFormatter new format: 'ports=[ 80,443 ] # public'.
(TOMLFormatter new preview: 'a=1' , String lf , 'b=2' from: 1 to: 1) contents.

I read the result again before I answer it. If a token or a comment differs, I signal a TOMLFormatError. Invalid TOML signals a TOMLParseError.
"
Class {
	#name : 'TOMLFormatter',
	#superclass : 'Object',
	#instVars : [
		'style'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'formatting' }
TOMLFormatter >> format: aString [
	"Answer the text with the new layout."

	^ (self preview: aString) contents
]

{ #category : 'formatting' }
TOMLFormatter >> formatUTF8: bytes [

	^ (self previewUTF8: bytes) contents utf8Encoded
]

{ #category : 'initialization' }
TOMLFormatter >> initialize [

	super initialize.
	style := TOMLFormatStyle new
]

{ #category : 'private' }
TOMLFormatter >> layoutOf: aRootNode [

	^ TOMLLayout new
		  style: style root: aRootNode;
		  yourself
]

{ #category : 'previewing' }
TOMLFormatter >> preview: aString [

	| root |
	root := TOMLSyntaxReader parse: aString copy.
	^ self previewOf: root range: (root start to: root source size) edits: (self layoutOf: root) edits
]

{ #category : 'previewing' }
TOMLFormatter >> preview: aString at: path [
	"Select a table by its path, with an index for an array of tables. An empty path selects what is before the first table."

	^ self previewDocument: (TOMLDocument fromString: aString) at: path
]

{ #category : 'previewing' }
TOMLFormatter >> preview: aString from: first to: last [
	"Select the lines that hold these characters. A value on several lines is selected as a whole."

	| root |
	root := TOMLSyntaxReader parse: aString copy.
	^ self previewOf: root lines: (root linesFrom: first to: last)
]

{ #category : 'previewing' }
TOMLFormatter >> previewDocument: aDocument at: path [

	| root |
	root := TOMLSyntaxReader parse: aDocument contents.
	^ self previewOf: root lines: (aDocument linesAt: path in: root)
]

{ #category : 'private' }
TOMLFormatter >> previewOf: aRootNode lines: lines [

	^ self previewOf: aRootNode range: lines edits: ((self layoutOf: aRootNode) editsFor: lines)
]

{ #category : 'private' }
TOMLFormatter >> previewOf: aRootNode range: anInterval edits: associations [

	^ (TOMLFormatPreview source: aRootNode source range: anInterval replacements: associations)
		  checkAgainst: aRootNode;
		  yourself
]

{ #category : 'previewing' }
TOMLFormatter >> previewUTF8: bytes [

	^ self preview: (TOMLReader decodeUTF8: bytes)
]

{ #category : 'accessing' }
TOMLFormatter >> style [

	^ style
]

{ #category : 'accessing' }
TOMLFormatter >> style: aStyle [

	style := aStyle
]
