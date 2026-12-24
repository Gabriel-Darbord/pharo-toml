"
The header of a table or of one element in an array of tables. The keys keep their spelling in the source. The path holds their values.

(TOMLSyntaxReader parse: '[[servers.""eu.west""]]') children first path.
"
Class {
	#name : 'TOMLHeaderNode',
	#superclass : 'TOMLSyntaxNode',
	#instVars : [
		'keys',
		'path',
		'repeated'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'private' }
TOMLHeaderNode >> contentMatches: aNode in: source with: otherSource [

	^ repeated = aNode isRepeated and: [
			  self
				  matchAll: keys
				  with: aNode keys
				  in: source
				  with: otherSource ]
]

{ #category : 'testing' }
TOMLHeaderNode >> endsGroup [

	^ true
]

{ #category : 'testing' }
TOMLHeaderNode >> isHeader [

	^ true
]

{ #category : 'testing' }
TOMLHeaderNode >> isRepeated [
	"Do I add an element to an array of tables?"

	^ repeated
]

{ #category : 'accessing' }
TOMLHeaderNode >> keys [

	^ keys
]

{ #category : 'initialization' }
TOMLHeaderNode >> keys: tokens path: aPath repeated: aBoolean [

	keys := tokens.
	path := aPath.
	repeated := aBoolean
]

{ #category : 'formatting' }
TOMLHeaderNode >> layoutLineIn: aLayout [

	aLayout layoutHeader: self
]

{ #category : 'accessing' }
TOMLHeaderNode >> path [

	^ path
]
