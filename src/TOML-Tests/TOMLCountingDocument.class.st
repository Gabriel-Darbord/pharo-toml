"
Count how often one edit rebuilds the source index.

(TOMLCountingDocument fromString: 'port = 80') readCount.
"
Class {
	#name : 'TOMLCountingDocument',
	#superclass : 'TOMLDocument',
	#instVars : [
		'readCount'
	],
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'indexing' }
TOMLCountingDocument >> read: text [

	readCount := self readCount + 1.
	super read: text
]

{ #category : 'accessing' }
TOMLCountingDocument >> readCount [

	^ readCount ifNil: [ 0 ]
]
