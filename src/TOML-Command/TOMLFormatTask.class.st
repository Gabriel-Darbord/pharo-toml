"
I am one run of the toml-format command, without the image around it. I take arguments and three binary streams. My run answers the exit status:

- 0: every document has the right layout, or the task wrote it;
- 1: the task could not run: wrong arguments, a file it cannot read or refuses to write, an unexpected error. Pharo itself uses this status when it fails;
- 2: a document is not valid TOML 1.1;
- 3: the layout of a document must change.

When several apply, I answer the first in this list after 0.

task := TOMLFormatTask new.
task arguments: #('--check' '-') in: 'a=1' utf8Encoded readStream out: out err: err.
task run. ""3""
"
Class {
	#name : 'TOMLFormatTask',
	#superclass : 'Object',
	#instVars : [
		'arguments',
		'in',
		'out',
		'err',
		'formatter',
		'names',
		'modes',
		'inputs',
		'status'
	],
	#category : 'TOML-Command',
	#package : 'TOML-Command'
}

{ #category : 'accessing' }
TOMLFormatTask class >> help [

	^ 'Usage: toml-format [options] [--] file...

Check or change the layout of TOML 1.1 files. Use - for the standard input.
Without --check, --diff or --write, print one formatted document.

  --check              report each file whose layout must change
  --diff               print the changes as a unified diff
  --write              replace the files whose layout must change
  --option name=value  set an option of the style, such as column_width=100
  --help               print this text

Exit status:
  0  nothing to change, or the change was written
  1  the command could not run, or a file could not be read or written
  2  a document is not valid TOML
  3  a layout must change (--check and --diff)
' withUnixLineEndings
]

{ #category : 'initialization' }
TOMLFormatTask >> arguments: strings in: input out: output err: errors [

	arguments := strings.
	in := input.
	out := output.
	err := errors
]

{ #category : 'constants' }
TOMLFormatTask >> changesRequired [

	^ 3
]

{ #category : 'arguments' }
TOMLFormatTask >> checkArguments [

	names ifEmpty: [ self refuse: 'name a file, or use - for the standard input; see --help' ].
	((modes includes: #write) and: [ modes size > 1 ]) ifTrue: [ self refuse: '--write does not go with --check or --diff' ].
	(modes isEmpty and: [ names size > 1 ]) ifTrue: [ self refuse: 'use --check, --diff or --write with several files' ]
]

{ #category : 'running' }
TOMLFormatTask >> createInputs [
	"Take a file once, even when two arguments name it."

	| seen |
	seen := Set new.
	inputs := OrderedCollection new.
	names do: [ :name |
			| input key |
			name ifEmpty: [ self refuse: 'a file name is empty' ].
			input := name = '-'
				         ifTrue: [ TOMLFormatInput name: '<stdin>' stream: in ]
				         ifFalse: [ TOMLFormatFile name: name ].
			key := name = '-'
				       ifTrue: [ name ]
				       ifFalse: [ input reference fullName ].
			(seen includes: key) ifFalse: [
					seen add: key.
					inputs add: input ] ]
]

{ #category : 'constants' }
TOMLFormatTask >> failed [

	^ 1
]

{ #category : 'running' }
TOMLFormatTask >> for: name do: aBlock [
	"Report a failure of the block under this name."

	[
		aBlock
			on: TOMLParseError
			do: [ :error |
					self report: name at: error line @ error column message: error reason.
					self raiseStatus: self invalid ] ]
		on: Error
		do: [ :error |
				self report: name message: error messageText.
				self raiseStatus: self failed ]
]

{ #category : 'running' }
TOMLFormatTask >> formatInputs [

	self checkArguments.
	self createInputs.
	inputs do: [ :each | self for: each name do: [ each previewWith: formatter ] ].
	(modes includes: #write) ifTrue: [ ^ self writeFiles ].
	modes ifEmpty: [ ^ self writeContents ].
	inputs select: #needsChange thenDo: [ :each | self showChange: each ]
]

{ #category : 'initialization' }
TOMLFormatTask >> initialize [

	super initialize.
	formatter := TOMLFormatter new.
	names := OrderedCollection new.
	modes := Set new.
	status := 0
]

{ #category : 'constants' }
TOMLFormatTask >> invalid [

	^ 2
]

{ #category : 'private' }
TOMLFormatTask >> raiseStatus: anInteger [
	"The most serious problem has the lowest number."

	status := status = 0
		          ifTrue: [ anInteger ]
		          ifFalse: [ status min: anInteger ]
]

{ #category : 'arguments' }
TOMLFormatTask >> readArguments [
	"After two dashes, every argument is a file."

	| words |
	words := arguments readStream.
	[ words atEnd ] whileFalse: [
			| word |
			word := words next.
			word = '--' ifTrue: [
					names addAll: words upToEnd.
					^ self ].
			(word = '-' or: [ (word beginsWith: '-') not ])
				ifTrue: [ names add: word ]
				ifFalse: [ self readOption: word from: words ] ]
]

{ #category : 'arguments' }
TOMLFormatTask >> readOption: word from: words [

	(#( '--check' '--diff' '--write' '--help' ) includes: word) ifTrue: [
			modes add: (word allButFirst: 2) asSymbol.
			^ self ].
	(word beginsWith: '--option=') ifTrue: [ ^ self readStyleOption: (word allButFirst: '--option=' size) ].
	word = '--option' ifFalse: [ self refuse: 'unknown option ' , word ].
	self readStyleOption: words next
]

{ #category : 'arguments' }
TOMLFormatTask >> readStyleOption: text [
	"The text is nil when the command line ends too early."

	(text isNotNil and: [ text includes: $= ]) ifFalse: [ self refuse: 'expected --option name=value' ].
	formatter style at: (text copyUpTo: $=) put: (text copyAfter: $=)
]

{ #category : 'private' }
TOMLFormatTask >> refuse: aString [

	TOMLFormatError signal: aString
]

{ #category : 'reporting' }
TOMLFormatTask >> report: aString [

	self write: aString , String lf on: err
]

{ #category : 'reporting' }
TOMLFormatTask >> report: name at: aPoint message: aString [

	self report: ('{1}:{2}:{3}: {4}' format: {
				 name.
				 aPoint x.
				 aPoint y.
				 aString })
]

{ #category : 'reporting' }
TOMLFormatTask >> report: name message: aString [

	self report: ('{1}: {2}' format: {
				 name.
				 aString })
]

{ #category : 'running' }
TOMLFormatTask >> run [
	"Answer the exit status."

	self for: 'toml-format' do: [
			self readArguments.
			(modes includes: #help)
				ifTrue: [ self write: self class help on: out ]
				ifFalse: [ self formatInputs ] ].
	^ status
]

{ #category : 'writing' }
TOMLFormatTask >> send: selector to: files [
	"Stop at the first failure."

	files do: [ :each |
			status = 0 ifFalse: [ ^ self ].
			self for: each name do: [
					each perform: selector.
					selector = #commit ifTrue: [ self report: each name message: 'written' ] ] ]
]

{ #category : 'running' }
TOMLFormatTask >> showChange: input [

	| count |
	self raiseStatus: self changesRequired.
	count := input preview replacements size.
	self report: input name at: input preview firstChange message: (count = 1
			 ifTrue: [ 'the layout must change here' ]
			 ifFalse: [ 'the layout must change in {1} places' format: { count } ]).
	(modes includes: #diff) ifTrue: [ self write: (input preview diffFor: input name) on: out ]
]

{ #category : 'private' }
TOMLFormatTask >> write: aString on: aBinaryStream [

	aBinaryStream
		nextPutAll: aString utf8Encoded;
		flush
]

{ #category : 'running' }
TOMLFormatTask >> writeContents [

	inputs first preview ifNotNil: [ :preview | self write: preview contents on: out ]
]

{ #category : 'writing' }
TOMLFormatTask >> writeFiles [
	"Check every input before the first change. Remove all temporary files in the end."

	| changed |
	inputs do: [ :each | self for: each name do: [ each checkWritable ] ].
	status = 0 ifFalse: [ ^ self report: 'toml-format' message: 'no file was written' ].
	changed := inputs select: #needsChange.
	[
		self send: #stage to: changed.
		self send: #checkUnchanged to: changed.
		self send: #commit to: changed ] ensure: [ changed do: #discard ]
]
