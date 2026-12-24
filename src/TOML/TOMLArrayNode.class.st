"
An array between square brackets. Its items are values.

(TOMLSyntaxReader parse: 'a = [1, 2]') children first value items size.
"
Class {
	#name : 'TOMLArrayNode',
	#superclass : 'TOMLContainerNode',
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'formatting' }
TOMLArrayNode >> layoutIn: aLayout [

	aLayout layoutArray: self
]
