"
A table between braces. Its items are entries. TOML 1.1 allows line breaks and comments between them.

(TOMLSyntaxReader parse: 'a = { b = 1 }') children first value items size.
"
Class {
	#name : 'TOMLInlineTableNode',
	#superclass : 'TOMLContainerNode',
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'formatting' }
TOMLInlineTableNode >> layoutIn: aLayout [

	aLayout layoutInlineTable: self
]
