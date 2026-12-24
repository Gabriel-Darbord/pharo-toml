"
I am the standard input, one of the documents that the command formats.

(TOMLFormatInput name: '<stdin>' stream: #[ 97 61 49 ] readStream) previewWith: TOMLFormatter new.
"
Class {
	#name : 'TOMLFormatInput',
	#superclass : 'Object',
	#instVars : [
		'name',
		'stream',
		'bytes',
		'preview'
	],
	#category : 'TOML-Command',
	#package : 'TOML-Command'
}

{ #category : 'instance creation' }
TOMLFormatInput class >> name: aString stream: aBinaryStream [

	^ self new
		  name: aString stream: aBinaryStream;
		  yourself
]

{ #category : 'writing' }
TOMLFormatInput >> checkWritable [

	self refuse: 'cannot write to the standard input'
]

{ #category : 'accessing' }
TOMLFormatInput >> identity [
	"Two names of the same document have equal identities."

	^ name
]

{ #category : 'accessing' }
TOMLFormatInput >> name [

	^ name
]

{ #category : 'initialization' }
TOMLFormatInput >> name: aString stream: aBinaryStream [

	name := aString.
	stream := aBinaryStream
]

{ #category : 'testing' }
TOMLFormatInput >> needsChange [

	^ preview isNotNil and: [ preview isClean not ]
]

{ #category : 'accessing' }
TOMLFormatInput >> preview [
	"Nil until a formatter accepts the contents."

	^ preview
]

{ #category : 'reading' }
TOMLFormatInput >> previewWith: aFormatter [

	bytes := self readBytes.
	preview := aFormatter previewUTF8: bytes
]

{ #category : 'reading' }
TOMLFormatInput >> readBytes [

	^ stream upToEnd
]

{ #category : 'writing' }
TOMLFormatInput >> refuse: aString [

	TOMLFormatError signal: aString
]
