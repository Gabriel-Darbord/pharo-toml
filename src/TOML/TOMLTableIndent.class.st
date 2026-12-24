"
The indentation of the headers read so far, as a tree of keys. A header goes one level under the latest header whose path starts its own path. The tree finds that header without a search through all the previous ones.

TOMLTableIndent new record: #('a') level: 0 order: 1; levelOf: #('a' 'b') default: 0.
"
Class {
	#name : 'TOMLTableIndent',
	#superclass : 'Object',
	#instVars : [
		'children',
		'order',
		'level'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'private' }
TOMLTableIndent >> childAt: key [

	children ifNil: [ children := Dictionary new ].
	^ children at: key ifAbsentPut: [ self class new ]
]

{ #category : 'private' }
TOMLTableIndent >> childAt: key ifAbsent: aBlock [

	children ifNil: [ ^ aBlock value ].
	^ children at: key ifAbsent: aBlock
]

{ #category : 'initialization' }
TOMLTableIndent >> initialize [

	super initialize.
	order := 0
]

{ #category : 'accessing' }
TOMLTableIndent >> level [

	^ level
]

{ #category : 'private' }
TOMLTableIndent >> levelBelow: default [

	^ order = 0
		  ifTrue: [ default ]
		  ifFalse: [ level + 1 ]
]

{ #category : 'accessing' }
TOMLTableIndent >> levelOf: path default: anInteger [
	"Only a strict prefix counts, so the elements of an array of tables share one level."

	| node latest |
	node := latest := self.
	path allButLastDo: [ :key |
			node := node childAt: key ifAbsent: [ ^ latest levelBelow: anInteger ].
			node order > latest order ifTrue: [ latest := node ] ].
	^ latest levelBelow: anInteger
]

{ #category : 'accessing' }
TOMLTableIndent >> order [
	"The place in the document of the latest header with exactly this path, or zero."

	^ order
]

{ #category : 'accessing' }
TOMLTableIndent >> record: path level: anInteger order: position [

	| node |
	node := self.
	path do: [ :key | node := node childAt: key ].
	node setLevel: anInteger order: position
]

{ #category : 'private' }
TOMLTableIndent >> setLevel: anInteger order: position [

	level := anInteger.
	order := position
]
