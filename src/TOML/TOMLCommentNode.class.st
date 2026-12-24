"
One comment, from the hash sign to the end of its line. It is a child of a container when it has a line of its own, and the comment of another node when it follows that node.

(TOMLSyntaxReader parse: '# local settings') children first.
"
Class {
	#name : 'TOMLCommentNode',
	#superclass : 'TOMLSyntaxNode',
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'testing' }
TOMLCommentNode >> isComment [

	^ true
]

{ #category : 'testing' }
TOMLCommentNode >> isItem [

	^ false
]

{ #category : 'formatting' }
TOMLCommentNode >> layoutLineIn: aLayout [

	aLayout layoutCommentLine: self
]
