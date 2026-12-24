"
I am a file that the command formats. I replace it in two steps, so that a failure leaves the old file complete:

- stage writes the new contents to a temporary file in the same directory, with the same permissions;
- commit checks that nobody changed the file since I read it, then renames the temporary file over it.

I refuse a symbolic link, a file with several hard links and anything that is not a regular file. I also refuse a file that the user cannot write, or one in a directory that the user cannot write.

file := TOMLFormatFile name: 'settings.toml'.
file previewWith: TOMLFormatter new.
file checkWritable.
[ file stage; commit ] ensure: [ file discard ]
"
Class {
	#name : 'TOMLFormatFile',
	#superclass : 'TOMLFormatInput',
	#instVars : [
		'reference',
		'permissions',
		'temporary'
	],
	#category : 'TOML-Command',
	#package : 'TOML-Command'
}

{ #category : 'instance creation' }
TOMLFormatFile class >> name: aString [

	^ self name: aString reference: aString asFileReference
]

{ #category : 'instance creation' }
TOMLFormatFile class >> name: aString reference: aFileReference [

	^ self new
		  name: aString reference: aFileReference;
		  yourself
]

{ #category : 'writing' }
TOMLFormatFile >> checkStaged [
	"A full disk can cut a file without an error."

	(temporary permissions = permissions and: [
		 (temporary binaryReadStreamDo: [ :file | file upToEnd ]) = preview contents utf8Encoded ]) ifFalse: [
		self refuse: 'could not write the temporary file' ]
]

{ #category : 'writing' }
TOMLFormatFile >> checkUnchanged [
	"Another program could have replaced or changed the file after we read it."

	(reference exists and: [ reference isSymlink not and: [ reference permissions = permissions and: [ self readBytes = bytes ] ] ])
		ifFalse: [ self refuse: 'changed while it was formatted' ]
]

{ #category : 'writing' }
TOMLFormatFile >> checkWritable [

	reference isSymlink ifTrue: [ self refuse: 'is a symbolic link; name the file it points to' ].
	reference isRegular ifFalse: [ self refuse: 'is not a regular file' ].
	reference numberOfHardLinks > 1 ifTrue: [ self refuse: 'has other hard links; they would keep the old contents' ].
	reference isWritable ifFalse: [ self refuse: 'cannot write to this file' ].
	reference parent isWritable ifFalse: [ self refuse: 'cannot write to the directory of this file' ].
	permissions := reference permissions
]

{ #category : 'writing' }
TOMLFormatFile >> commit [
	"Rename in one step, over the old file. The primitive answers nil when it fails."

	self checkUnchanged.
	(self rename: temporary over: reference) ifNil: [ self refuse: 'could not replace the file' ].
	temporary := nil
]

{ #category : 'writing' }
TOMLFormatFile >> discard [
	"Remove the temporary file, if it is still there."

	temporary ifNil: [ ^ self ].
	temporary deleteIfAbsent: [ ].
	temporary := nil
]

{ #category : 'accessing' }
TOMLFormatFile >> identity [
	"The device and the number of the file, because one file can have several paths: through a link to a directory, or in another letter case. A link to the file has its own number, so checkWritable can still refuse it. Some systems give no number."

	| attributes |
	attributes := [ File fileAttributes: reference fullName mask: 2r101 ]
		              on: FileException
		              do: [ ^ reference fullName ].
	^ (attributes at: 3) = 0
		  ifTrue: [ reference fullName ]
		  ifFalse: [ attributes copyFrom: 3 to: 4 ]
]

{ #category : 'initialization' }
TOMLFormatFile >> name: aString reference: aFileReference [

	name := aString.
	reference := aFileReference asAbsolute
]

{ #category : 'reading' }
TOMLFormatFile >> readBytes [

	reference exists ifFalse: [ self refuse: 'no such file' ].
	reference isDirectory ifTrue: [ self refuse: 'is a directory' ].
	reference isReadable ifFalse: [ self refuse: 'cannot read this file' ].
	^ reference binaryReadStreamDo: [ :in | in upToEnd ]
]

{ #category : 'private' }
TOMLFormatFile >> rename: source over: target [

	^ File rename: (File encodePathString: source fullName) to: (File encodePathString: target fullName)
]

{ #category : 'writing' }
TOMLFormatFile >> stage [
	"Set the permissions before the contents, so that nobody else can read them meanwhile."

	temporary := reference parent / ('.{1}.{2}.tmp' format: {
			              reference basename.
			              UUID new asString }).
	[ temporary binaryWriteStreamDo: [ :file |  ] ]
		on: FileException
		do: [ self refuse: 'could not create a temporary file in the same directory' ].
	temporary permissions: permissions.
	temporary binaryWriteStreamDo: [ :file | file nextPutAll: preview contents utf8Encoded ].
	self checkStaged
]
