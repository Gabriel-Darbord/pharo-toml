"
I run the toml-format command on real files in a temporary directory. I check the exit status, both output streams and the files.
"
Class {
	#name : 'TOMLFormatTaskTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'in',
		'out',
		'err'
	],
	#category : 'TOML-Command-Tests',
	#package : 'TOML-Command-Tests'
}

{ #category : 'helpers' }
TOMLFormatTaskTest >> assertOnlyFiles: names [
	"No temporary file stays."

	self assertCollection: (directory children collect: #basename) hasSameElements: names
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> contentsOf: aFileReference [

	^ (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) utf8Decoded
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> errors [

	^ err contents utf8Decoded
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> file: name with: aString [

	| file |
	file := directory / name.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: aString utf8Encoded ].
	^ file
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> makeLink: options to: file named: name [

	| command |
	command := String streamContents: [ :stream |
			           stream << 'ln'.
			           options , {
				           file fullName.
				           (directory / name) fullName } do: [ :each | stream << ' ''' << each << '''' ] ].
	self assert: (LibC runCommand: command) equals: 0
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> output [

	^ out contents utf8Decoded
]

{ #category : 'running' }
TOMLFormatTaskTest >> setUp [

	super setUp.
	directory := FileLocator temp asFileReference / ('toml-format-' , UUID new asString).
	directory ensureCreateDirectory.
	in := #[  ] readStream
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> stagedFileOn: aFileReference [

	^ (TOMLFormatFile name: aFileReference fullName)
		  previewWith: TOMLFormatter new;
		  checkWritable;
		  stage;
		  yourself
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> statusOf: arguments [

	^ (self taskWith: arguments) run
]

{ #category : 'helpers' }
TOMLFormatTaskTest >> taskWith: arguments [

	out := WriteStream on: ByteArray new.
	err := WriteStream on: ByteArray new.
	^ TOMLFormatTask new
		  arguments: arguments
		  in: in
		  out: out
		  err: err;
		  yourself
]

{ #category : 'running' }
TOMLFormatTaskTest >> tearDown [

	directory ensureDeleteAll.
	super tearDown
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testCheckCleanFile [

	| file |
	file := self file: 'a.toml' with: 'a = 1' , String lf.
	self
		assert: (self statusOf: {
					 '--check'.
					 file fullName })
		equals: 0.
	self assertEmpty: self output.
	self assertEmpty: self errors
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testCheckReportsPlace [

	| file |
	file := self file: 'a.toml' with: 'a = 1' , String lf , 'b=2' , String lf.
	self
		assert: (self statusOf: {
					 '--check'.
					 file fullName })
		equals: 3.
	self assertEmpty: self output.
	self assert: self errors equals: file fullName , ':2:2: the layout must change here' , String lf.
	self assert: (self contentsOf: file) equals: 'a = 1' , String lf , 'b=2' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testDashesEndOptions [

	self assert: (self statusOf: #( '--check' '--' '--diff' )) equals: 1.
	self assert: self errors equals: '--diff: no such file' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testDiff [

	in := 'a=1
' withUnixLineEndings utf8Encoded readStream.
	self assert: (self statusOf: #( '--diff' '-' )) equals: 3.
	self assert: self output equals: '--- a/<stdin>
+++ b/<stdin>
@@ -1,1 +1,1 @@
-a=1
+a = 1
' withUnixLineEndings
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testDirectoryIsNoFile [

	self
		assert: (self statusOf: {
					 '--check'.
					 directory fullName })
		equals: 1.
	self assert: self errors equals: directory fullName , ': is a directory' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testFormatFileRefusesChangedFile [

	| file input |
	file := self file: 'a.toml' with: 'a=1'.
	input := self stagedFileOn: file.
	self file: 'a.toml' with: 'a=2'.
	self
		should: [ input commit ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'changed while'
		description: 'Another program wrote it'.
	input discard.
	self assert: (self contentsOf: file) equals: 'a=2'.
	self assertOnlyFiles: #( 'a.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testFormatFileRefusesNewLink [

	| file other input |
	file := self file: 'a.toml' with: 'a=1'.
	other := self file: 'b.toml' with: 'a=1'.
	input := self stagedFileOn: file.
	file delete.
	self makeLink: #( '-s' ) to: other named: 'a.toml'.
	self
		should: [ input commit ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'changed while'
		description: 'A link replaced it'.
	input discard.
	self assert: (self contentsOf: other) equals: 'a=1'.
	self assertOnlyFiles: #( 'a.toml' 'b.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testHelp [

	self assert: (self statusOf: #( '--help' )) equals: 0.
	self assert: self output equals: TOMLFormatTask help
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testInvalidUTF8 [

	in := #[ 97 61 34 255 34 ] readStream.
	self assert: (self statusOf: #( '-' )) equals: 2.
	self assertEmpty: self output.
	self assert: (self errors beginsWith: '<stdin>:1:4: ')
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testInvalidWinsOverChange [

	| good bad |
	good := self file: 'good.toml' with: 'b=2'.
	bad := self file: 'bad.toml' with: 'a = 1' , String lf , 'a = 2'.
	self
		assert: (self statusOf: {
					 '--check'.
					 good fullName.
					 bad fullName })
		equals: 2.
	self assert: (self errors includesSubstring: bad fullName , ':2:').
	self assert: (self errors includesSubstring: good fullName , ':1:2: ')
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testMissingFileWinsOverInvalid [

	| bad |
	bad := self file: 'bad.toml' with: 'a ='.
	self
		assert: (self statusOf: {
					 '--check'.
					 bad fullName.
					 (directory / 'none.toml') fullName })
		equals: 1.
	self assert: (self errors includesSubstring: 'none.toml: no such file').
	self assert: (self errors includesSubstring: 'bad.toml:1:')
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testOptions [

	in := 'a = [1,2]' utf8Encoded readStream.
	self assert: (self statusOf: #( '--option' 'compact_arrays=false' '--option=trailing_newline=false' '-' )) equals: 0.
	self assert: self output equals: 'a = [ 1, 2 ]'
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testSameFileInAnotherLetterCase [

	| file other |
	file := self file: 'a.toml' with: 'a=1'.
	other := directory / 'A.toml'.
	other exists ifFalse: [ ^ self skip: 'This file system tells the names apart' ].
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName.
					 other fullName })
		equals: 0.
	self assert: self errors equals: file fullName , ': written' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testSameFileThroughLinkedDirectory [

	| file |
	(directory / 'real') ensureCreateDirectory.
	file := self file: 'real/a.toml' with: 'a=1'.
	self makeLink: #( '-s' ) to: file parent named: 'linked'.
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName.
					 (directory / 'linked' / 'a.toml') fullName })
		equals: 0.
	self assert: self errors equals: file fullName , ': written' , String lf.
	self assert: (self contentsOf: file) equals: 'a = 1' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testSameFileTwice [

	| file |
	file := self file: 'a.toml' with: 'a=1'.
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName.
					 file fullName })
		equals: 0.
	self assert: (self contentsOf: file) equals: 'a = 1' , String lf
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testStandardInput [

	in := 'a=1' utf8Encoded readStream.
	self assert: (self statusOf: #( '-' )) equals: 0.
	self assert: self output equals: 'a = 1' , String lf.
	self assertEmpty: self errors
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testStandardInputCannotBeWritten [

	in := 'a=1' utf8Encoded readStream.
	self assert: (self statusOf: #( '--write' '-' )) equals: 1.
	self assertEmpty: self output.
	self assert: (self errors includesSubstring: '<stdin>: cannot write')
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWrite [

	| file clean time |
	file := self file: 'a.toml' with: 'a=1 # one'.
	clean := self file: 'clean.toml' with: 'b = 2' , String lf.
	file permissions: (FileSystemPermission posixPermissions: 8r640).
	time := clean modificationTime.
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName.
					 clean fullName })
		equals: 0.
	self assert: (self contentsOf: file) equals: 'a = 1 # one' , String lf.
	self assert: file permissions equals: (FileSystemPermission posixPermissions: 8r640).
	self assert: clean modificationTime equals: time.
	self assert: self errors equals: file fullName , ': written' , String lf.
	self assertOnlyFiles: #( 'a.toml' 'clean.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteCleansUpAfterFailure [
	"The second file has a name that leaves no room for the name of its temporary file."

	| free long |
	free := self file: 'free.toml' with: 'a=1'.
	long := self file: (String new: 240 withAll: $a) , '.toml' with: 'a=1'.
	self
		assert: (self statusOf: {
					 '--write'.
					 free fullName.
					 long fullName })
		equals: 1.
	self assert: self errors equals: long fullName , ': could not create a temporary file in the same directory' , String lf.
	self assert: (self contentsOf: free) equals: 'a=1'.
	self assert: (self contentsOf: long) equals: 'a=1'.
	self assertOnlyFiles: {
			'free.toml'.
			long basename }
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteNothingWhenOneDirectoryIsReadOnly [

	| free locked |
	free := self file: 'free.toml' with: 'a=1'.
	(directory / 'locked') ensureCreateDirectory.
	locked := self file: 'locked/a.toml' with: 'a=1'.
	locked parent permissions: (FileSystemPermission posixPermissions: 8r500).
	[
		locked parent isWritable ifTrue: [ ^ self skip: 'The superuser can write every directory' ].
		self
			assert: (self statusOf: {
						 '--write'.
						 free fullName.
						 locked fullName })
			equals: 1.
		self assert: self errors equals: (String streamContents: [ :stream |
					 stream
						 << locked fullName;
						 << ': cannot write to the directory of this file';
						 lf;
						 << 'toml-format: no file was written';
						 lf ]).
		self assert: (self contentsOf: free) equals: 'a=1'.
		self assert: (self contentsOf: locked) equals: 'a=1'.
		self assertOnlyFiles: #( 'free.toml' 'locked' ) ] ensure: [
		locked parent permissions: (FileSystemPermission posixPermissions: 8r700) ]
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteNothingWhenOneFileIsReadOnly [

	| free locked |
	free := self file: 'free.toml' with: 'a=1'.
	locked := self file: 'locked.toml' with: 'a = 1' , String lf.
	locked permissions: (FileSystemPermission posixPermissions: 8r400).
	locked isWritable ifTrue: [ ^ self skip: 'The superuser can write every file' ].
	self
		assert: (self statusOf: {
					 '--write'.
					 free fullName.
					 locked fullName })
		equals: 1.
	self assert: (self contentsOf: free) equals: 'a=1'.
	self assertOnlyFiles: #( 'free.toml' 'locked.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteNothingWhenOneInputIsInvalid [

	| good bad |
	good := self file: 'good.toml' with: 'b=2'.
	bad := self file: 'bad.toml' with: 'a=1' , String lf , 'a=2'.
	self
		assert: (self statusOf: {
					 '--write'.
					 good fullName.
					 bad fullName })
		equals: 2.
	self assert: (self contentsOf: good) equals: 'b=2'.
	self assert: (self contentsOf: bad) equals: 'a=1' , String lf , 'a=2'.
	self assertOnlyFiles: #( 'good.toml' 'bad.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteRefusesFileAndItsLink [
	"A link is another file than the one it points to."

	| file |
	file := self file: 'a.toml' with: 'a=1'.
	self makeLink: #( '-s' ) to: file named: 'soft.toml'.
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName.
					 (directory / 'soft.toml') fullName })
		equals: 1.
	self assert: (self errors includesSubstring: 'is a symbolic link').
	self assert: (self contentsOf: file) equals: 'a=1'
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteRefusesLinks [

	| file |
	file := self file: 'a.toml' with: 'a=1'.
	self makeLink: #( '-s' ) to: file named: 'soft.toml'.
	self
		assert: (self statusOf: {
					 '--write'.
					 (directory / 'soft.toml') fullName })
		equals: 1.
	self assert: (self errors includesSubstring: 'is a symbolic link').
	self makeLink: #(  ) to: file named: 'hard.toml'.
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName })
		equals: 1.
	self assert: (self errors includesSubstring: 'other hard links').
	self assert: (self contentsOf: file) equals: 'a=1'.
	self assertOnlyFiles: #( 'a.toml' 'soft.toml' 'hard.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWriteRefusesReadOnlyFile [

	| file |
	file := self file: 'a.toml' with: 'a=1'.
	file permissions: (FileSystemPermission posixPermissions: 8r400).
	file isWritable ifTrue: [ ^ self skip: 'The superuser can write every file' ].
	self
		assert: (self statusOf: {
					 '--write'.
					 file fullName })
		equals: 1.
	self assert: (self errors includesSubstring: 'cannot write to this file').
	self assertOnlyFiles: #( 'a.toml' )
]

{ #category : 'tests' }
TOMLFormatTaskTest >> testWrongArguments [

	#( #(  ) #( '--check' ) #( '--unknown' '-' ) #( '--option' ) #( '--option' 'indent_tables' '-' )
	   #( '--option' 'no_such_option=1' '-' ) #( '--option' 'reorder_keys=true' '-' ) #( '--write' '--check' 'a' )
	   #( 'a' 'b' ) #( '--check' '' ) ) do: [ :arguments |
			self assert: (self statusOf: arguments) equals: 1.
			self assertEmpty: self output.
			self denyEmpty: self errors ]
]
