"
A TOML syntax or definition error. Positions are one-based character coordinates.

[ TOMLReader parse: 'x=' ] on: TOMLParseError do: [ :error | error column ].
"
Class {
	#name : 'TOMLParseError',
	#superclass : 'Error',
	#instVars : [
		'line',
		'column'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'accessing' }
TOMLParseError >> line [

	^ line
]

{ #category : 'accessing' }
TOMLParseError >> column [

	^ column
]

{ #category : 'signalling' }
TOMLParseError >> signal: aString line: lineNumber column: columnNumber [

	line := lineNumber.
	column := columnNumber.
	self signal: aString, ' at line ', line asString, ', column ', column asString
]
