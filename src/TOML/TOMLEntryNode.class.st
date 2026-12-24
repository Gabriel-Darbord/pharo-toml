"
One assignment in a table or an inline table. A dotted name has several keys.

(TOMLSyntaxReader parse: 'server.port = 80') children first keys size.
"
Class {
	#name : 'TOMLEntryNode',
	#superclass : 'TOMLSyntaxNode',
	#instVars : [
		'keys',
		'value'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'private' }
TOMLEntryNode >> contentMatches: aNode in: source with: otherSource [

	^ (self
		   matchAll: keys
		   with: aNode keys
		   in: source
		   with: otherSource) and: [ value matches: aNode value in: source with: otherSource ]
]

{ #category : 'testing' }
TOMLEntryNode >> isBroken [

	^ value isBroken
]

{ #category : 'testing' }
TOMLEntryNode >> isCommented [

	^ value isCommented
]

{ #category : 'accessing' }
TOMLEntryNode >> keys [

	^ keys
]

{ #category : 'initialization' }
TOMLEntryNode >> keys: tokens value: aNode [

	keys := tokens.
	value := aNode
]

{ #category : 'formatting' }
TOMLEntryNode >> layoutIn: aLayout [

	aLayout layoutEntry: self in: nil
]

{ #category : 'formatting' }
TOMLEntryNode >> layoutIn: aLayout row: rows [

	aLayout layoutEntry: self in: rows
]

{ #category : 'formatting' }
TOMLEntryNode >> layoutLineIn: aLayout [

	aLayout layoutLineEntry: self
]

{ #category : 'accessing' }
TOMLEntryNode >> value [

	^ value
]
