"
A TOML syntax or definition error. Positions are one-based character coordinates.

[ TOMLReader parse: 'x=' ] on: TOMLParseError do: [ :error | error column ].
"
Class {
	#name : 'TOMLParseError',
	#superclass : 'Error',
	#instVars : [
		'line',
		'column',
		'reason'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'accessing' }
TOMLParseError >> column [

	^ column
]

{ #category : 'accessing' }
TOMLParseError >> line [

	^ line
]

{ #category : 'accessing' }
TOMLParseError >> reason [
	"The message without the position."

	^ reason ifNil: [ self messageText ]
]

{ #category : 'signalling' }
TOMLParseError >> signal: aString line: lineNumber column: columnNumber [

	reason := aString.
	line := lineNumber.
	column := columnNumber.
	self signal: ('{1} at line {2}, column {3}' format: {
				 aString.
				 line.
				 column })
]
