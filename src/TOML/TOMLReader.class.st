"
Read one TOML 1.1 document. Use parse: for text or parseUTF8: for bytes.
The table definition state lives only during parsing, separate from the returned values.

TOMLReader parse: 'name = ''Ada'''.
"
Class {
	#name : 'TOMLReader',
	#superclass : 'Object',
	#instVars : [
		'source',
		'stream',
		'root',
		'current',
		'kinds',
		'document'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'reading' }
TOMLReader class >> decodeUTF8: bytes [
	"Zinc discards U+FEFF even inside a string. Preserve it for the parser."

	| text parts |
	parts := #[ 239 187 191 ] split: bytes.
	text := [ (Character value: 16rFEFF) asString join: (parts collect: #utf8Decoded) ]
		        on: ZnCharacterEncodingError
		        do: [ ^ self failDecoding: bytes ].
	text utf8Encoded = bytes ifFalse: [ ^ self failDecoding: bytes ].
	^ text
]

{ #category : 'private' }
TOMLReader class >> failDecoding: bytes [
	"Find the first invalid sequence. The text before it gives the line and the column."

	| index size text start |
	index := 1.
	[ (size := self sizeOfCharacterAt: index in: bytes) > 0 ] whileTrue: [ index := index + size ].
	text := self decodeUTF8: (bytes first: index - 1).
	start := text lastIndexOf: Character lf.
	(start = 0 and: [ text beginsWith: (Character value: 16rFEFF) asString ]) ifTrue: [ start := 1 ].
	TOMLParseError new signal: 'Invalid UTF-8' line: (text occurrencesOf: Character lf) + 1 column: text size - start + 1
]

{ #category : 'keys' }
TOMLReader class >> isBareKeyCharacter: char [

	^ (char between: $a and: $z) or: [ (char between: $A and: $Z) or: [ (char between: $0 and: $9) or: [ '_-' includes: char ] ] ]
]

{ #category : 'reading' }
TOMLReader class >> parse: aString [

	^ self new parse: aString
]

{ #category : 'reading' }
TOMLReader class >> parseUTF8: bytes [

	^ self parse: (self decodeUTF8: bytes)
]

{ #category : 'private' }
TOMLReader class >> sizeOfCharacterAt: index in: bytes [
	"Answer 0 at the end and for an invalid sequence: a wrong or missing byte, a longer form than needed, a surrogate or a code point above 10FFFF."

	| size code |
	code := bytes at: index ifAbsent: [ ^ 0 ].
	code < 16r80 ifTrue: [ ^ 1 ].
	size := #( 16rC0 16rE0 16rF0 16rF8 ) findFirst: [ :limit | code < limit ].
	size < 2 ifTrue: [ ^ 0 ].
	code := code bitAnd: (16rFF bitShift: 0 - size - 1).
	index + 1 to: index + size - 1 do: [ :i |
			| byte |
			byte := bytes at: i ifAbsent: [ ^ 0 ].
			(byte bitAnd: 16rC0) = 16r80 ifFalse: [ ^ 0 ].
			code := (code bitShift: 6) + (byte bitAnd: 16r3F) ].
	((code between: 16rD800 and: 16rDFFF) or: [ code > 16r10FFFF or: [ code < (#( 0 16r80 16r800 16r10000 ) at: size) ] ]) ifTrue: [
		^ 0 ].
	^ size
]

{ #category : 'tables' }
TOMLReader >> appendTableIn: parent key: key at: start [

	| tables |
	tables := parent at: key ifAbsentPut: [
			          | fresh |
			          fresh := OrderedCollection new.
			          kinds at: fresh put: #array.
			          fresh ].
	(kinds at: tables ifAbsent: [ nil ]) = #array ifFalse: [ self fail: 'Cannot append table to ' , key at: start ].
	tables add: Dictionary new.
	^ tables last
]

{ #category : 'scanning' }
TOMLReader >> atNewline [

	^ stream peek = Character lf or: [ stream peek = Character cr ]
]

{ #category : 'scanning' }
TOMLReader >> checkCharacter [

	| code |
	code := stream peek codePoint.
	((code < 32 and: [ code ~= 9 ]) or: [ code = 127 ]) ifTrue: [ self fail: 'Control character' ]
]

{ #category : 'scanning' }
TOMLReader >> consumeNewline [

	(stream peekFor: Character cr) ifTrue: [
			self expect: Character lf.
			^ true ].
	^ stream peekFor: Character lf
]

{ #category : 'dates and times' }
TOMLReader >> consumeTimeSeparator [

	((stream peekFor: $T) or: [ stream peekFor: $t ]) ifTrue: [ ^ true ].
	"Space after a date may just be trailing whitespace."
	(stream peekFor: Character space) ifFalse: [ ^ false ].
	(self hasDigitInBase: 10) ifTrue: [ ^ true ].
	stream skip: -1.
	^ false
]

{ #category : 'tables' }
TOMLReader >> defineTableIn: parent key: key at: start [

	| table |
	table := parent
		         at: key
		         ifPresent: [ :existing |
				         (kinds at: existing ifAbsent: [ nil ]) = #implicit ifFalse: [ self fail: 'Table already defined ' , key at: start ].
				         existing ]
		         ifAbsent: [ parent at: key put: Dictionary new ].
	kinds at: table put: #explicit.
	^ table
]

{ #category : 'tables' }
TOMLReader >> descendIn: parent key: key header: header at: start [
	"Headers may traverse defined tables and the last element of a table array.
	Dotted keys define each intermediate table and cannot reopen a header."

	| child kind |
	child := parent at: key ifAbsentPut: [
			         | fresh |
			         fresh := Dictionary new.
			         kinds at: fresh put: #implicit.
			         fresh ].
	kind := kinds at: child ifAbsent: [ self fail: 'Cannot extend value ' , key at: start ].
	header ifTrue: [
			^ kind = #array
				  ifTrue: [ child last ]
				  ifFalse: [ child ] ].
	(#( implicit dotted ) includes: kind) ifFalse: [ self fail: 'Table already defined ' , key at: start ].
	kinds at: child put: #dotted.
	^ child
]

{ #category : 'scanning' }
TOMLReader >> expect: character [

	(stream peekFor: character) ifFalse: [ self fail: 'Expected ' , character asString ]
]

{ #category : 'scanning' }
TOMLReader >> expectWord: word [

	word do: [ :char | self expect: char ]
]

{ #category : 'errors' }
TOMLReader >> fail: message [

	self fail: message at: stream position
]

{ #category : 'errors' }
TOMLReader >> fail: message at: position [

	| line start |
	line := 1.
	start := (source beginsWith: (Character value: 16rFEFF) asString)
		         ifTrue: [ 1 ]
		         ifFalse: [ 0 ].
	1 to: position do: [ :i |
			(source at: i) = Character lf ifTrue: [
					line := line + 1.
					start := i ] ].
	TOMLParseError new signal: message line: line column: position - start + 1
]

{ #category : 'strings' }
TOMLReader >> finishMultilineOn: out quote: quote [
	"One quote is consumed. Runs of four or five end with a triple delimiter."

	| count |
	count := 1.
	[ count < 5 and: [ stream peekFor: quote ] ] whileTrue: [ count := count + 1 ].
	(count rem: 3) timesRepeat: [ out nextPut: quote ].
	^ count >= 3
]

{ #category : 'numbers' }
TOMLReader >> hasDigitInBase: base [

	^ stream atEnd not and: [ stream peek codePoint < 128 and: [ stream peek digitValue between: 0 and: base - 1 ] ]
]

{ #category : 'dates and times' }
TOMLReader >> hasDigitPrefix: count followedBy: separator [

	| start |
	start := stream position.
	(source at: start + count + 1 ifAbsent: [ nil ]) = separator ifFalse: [ ^ false ].
	1 to: count do: [ :i | ((source at: start + i) between: $0 and: $9) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'reading' }
TOMLReader >> index: aDocument [

	document := aDocument
]

{ #category : 'reading' }
TOMLReader >> parse: aString [

	source := aString.
	stream := source readStream.
	stream peekFor: (Character value: 16rFEFF).
	kinds := IdentityDictionary new.
	current := root := Dictionary new.
	self skipLayout.
	[ stream atEnd ] whileFalse: [
			(stream peekFor: $[)
				ifTrue: [ self readHeader ]
				ifFalse: [ self readPairInto: current ].
			self skipSpaces.
			self skipComment.
			(stream atEnd or: [ self skipLineEnd ]) ifFalse: [ self fail: 'Expected end of line' ].
			self skipLayout ].
	^ root
]

{ #category : 'values' }
TOMLReader >> readArray [

	| items |
	items := OrderedCollection new.
	self readItemsUntil: $] do: [ items add: self readArrayItem ].
	^ items asArray
]

{ #category : 'values' }
TOMLReader >> readArrayItem [

	^ self readValue
]

{ #category : 'strings' }
TOMLReader >> readCharacterOn: out quote: quote multiline: multi [

	(quote = $" and: [ stream peekFor: $\ ]) ifTrue: [ ^ self readEscapeOn: out multiline: multi ].
	(multi and: [ self consumeNewline ]) ifTrue: [ ^ out lf ].
	self checkCharacter.
	out nextPut: stream next
]

{ #category : 'dates and times' }
TOMLReader >> readDate [

	| year month day date time offset |
	year := self readDigits: 4.
	self expect: $-.
	month := self readDigits: 2.
	self expect: $-.
	day := self readDigits: 2.
	date := [ Date year: year month: month day: day ]
		        on: DateError
		        do: [ :error | self fail: error messageText ].
	self consumeTimeSeparator ifFalse: [ ^ date ].
	time := self readTime.
	offset := self readOffset.
	offset ifNil: [ ^ TOMLLocalDateTime date: date time: time ].
	^ DateAndTime
		  year: year
		  month: month
		  day: day
		  hour: time hour
		  minute: time minute
		  second: time second
		  nanoSecond: time nanoSecond
		  offset: offset
]

{ #category : 'numbers' }
TOMLReader >> readDecimal: whole negative: negative [

	| number |
	number := (stream atEnd not and: [ '.eE' includes: stream peek ])
		          ifTrue: [ self readFloatStartingWith: whole ]
		          ifFalse: [ whole ].
	^ negative
		  ifTrue: [ number negated ]
		  ifFalse: [ number ]
]

{ #category : 'dates and times' }
TOMLReader >> readDigits: count [

	| value |
	value := 0.
	count timesRepeat: [
			(self hasDigitInBase: 10) ifFalse: [ self fail: 'Expected decimal digit' ].
			value := value * 10 + stream next digitValue ].
	^ value
]

{ #category : 'numbers' }
TOMLReader >> readDigitsInBase: base [
	"Require a digit before and after each separator."

	^ String streamContents: [ :out |
			  [
				  (self hasDigitInBase: base) ifFalse: [ self fail: 'Expected digit' ].
				  [ self hasDigitInBase: base ] whileTrue: [ out nextPut: stream next ].
				  stream peekFor: $_ ] whileTrue ]
]

{ #category : 'strings' }
TOMLReader >> readEscapeOn: out multiline: multi [

	| char index |
	(multi and: [ self startsContinuation ]) ifTrue: [
			self skipSpaces.
			self consumeNewline ifFalse: [ self fail: 'Expected newline' ].
			[
				self skipSpaces.
				self consumeNewline ] whileTrue.
			^ self ].
	char := stream next.
	index := '"\btnfre' indexOf: char.
	index > 0 ifTrue: [ ^ out nextPut: (Character value: (#( 34 92 8 9 10 12 13 27 ) at: index)) ].
	index := 'xuU' indexOf: char.
	index = 0 ifTrue: [ self fail: 'Invalid escape' ].
	out nextPut: (self readUnicode: (#( 2 4 8 ) at: index))
]

{ #category : 'numbers' }
TOMLReader >> readFloatStartingWith: whole [
	"Force a decimal point so even 1e0 and -0e0 are read as floats."

	| literal |
	literal := String streamContents: [ :out |
			           out
				           print: whole;
				           nextPut: $..
			           out nextPutAll: ((stream peekFor: $.)
					            ifTrue: [ self readDigitsInBase: 10 ]
					            ifFalse: [ '0' ]).
			           ((stream peekFor: $e) or: [ stream peekFor: $E ]) ifTrue: [
					           out nextPut: $e.
					           (stream peekFor: $-)
						           ifTrue: [ out nextPut: $- ]
						           ifFalse: [ stream peekFor: $+ ].
					           out nextPutAll: (self readDigitsInBase: 10) ] ].
	^ NumberParser parse: literal onError: [ :message | self fail: message ]
]

{ #category : 'tables' }
TOMLReader >> readHeader [

	| array headerStart |
	headerStart := stream position.
	array := stream peekFor: $[.
	current := self readPathIn: root header: true then: [ :parent :key :start |
			           self expect: $].
			           array
				           ifTrue: [
						           self expect: $].
						           self appendTableIn: parent key: key at: start ]
				           ifFalse: [ self defineTableIn: parent key: key at: start ] ].
	document ifNotNil: [ document header: current from: headerStart to: stream position ]
]

{ #category : 'values' }
TOMLReader >> readInlineTable [
	"Leave the inline root unregistered so later paths cannot extend it."

	| table |
	table := Dictionary new.
	document ifNotNil: [ document inline: table after: stream position ].
	self readItemsUntil: $} do: [ self readPairInto: table ].
	^ table
]

{ #category : 'numbers' }
TOMLReader >> readIntegerInBase: base [
	"Accumulate digits directly. Most numeric values never need a token string."

	| value |
	value := 0.
	[
		(self hasDigitInBase: base) ifFalse: [ self fail: 'Expected digit' ].
		[ self hasDigitInBase: base ] whileTrue: [ value := value * base + stream next digitValue ].
		stream peekFor: $_ ] whileTrue.
	^ value
]

{ #category : 'values' }
TOMLReader >> readItemsUntil: delimiter do: readItem [

	self skipLayout.
	[ stream peekFor: delimiter ] whileFalse: [
			readItem value.
			self skipLayout.
			(stream peekFor: delimiter) ifTrue: [ ^ self ].
			self skipSeparator.
			self skipLayout ]
]

{ #category : 'keys' }
TOMLReader >> readKey [

	| start |
	stream peek = $" ifTrue: [ ^ self readStringAllowMultiline: false ].
	stream peek = $' ifTrue: [ ^ self readStringAllowMultiline: false ].
	start := stream position.
	[ stream atEnd not and: [ self class isBareKeyCharacter: stream peek ] ] whileTrue: [ stream next ].
	stream position = start ifTrue: [ self fail: 'Expected key' ].
	^ source copyFrom: start + 1 to: stream position
]

{ #category : 'dates and times' }
TOMLReader >> readNanoseconds [

	| nanos place |
	(self hasDigitInBase: 10) ifFalse: [ self fail: 'Expected fractional seconds' ].
	nanos := 0.
	place := 100000000.
	[ self hasDigitInBase: 10 ] whileTrue: [
			nanos := nanos + (stream next digitValue * place).
			place := place // 10 ].
	^ nanos
]

{ #category : 'numbers' }
TOMLReader >> readNumber [

	| negative signed whole |
	negative := stream peekFor: $-.
	signed := negative or: [ stream peekFor: $+ ].
	stream peek = $i ifTrue: [
			self expectWord: 'inf'.
			^ negative
				  ifTrue: [ Float infinity negated ]
				  ifFalse: [ Float infinity ] ].
	stream peek = $n ifTrue: [
			self expectWord: 'nan'.
			^ Float nan ].
	whole := (stream peekFor: $0)
		         ifTrue: [
				         signed ifFalse: [ self readPrefixedInteger ifNotNil: [ :integer | ^ integer ] ].
				         0 ]
		         ifFalse: [ self readIntegerInBase: 10 ].
	^ self readDecimal: whole negative: negative
]

{ #category : 'values' }
TOMLReader >> readNumberOrDateTime [

	(self hasDigitPrefix: 4 followedBy: $-) ifTrue: [ ^ self readDate ].
	(self hasDigitPrefix: 2 followedBy: $:) ifTrue: [ ^ self readTime ].
	^ self readNumber
]

{ #category : 'dates and times' }
TOMLReader >> readOffset [

	| negative hour minute offset |
	((stream peekFor: $Z) or: [ stream peekFor: $z ]) ifTrue: [ ^ Duration zero ].
	negative := stream peekFor: $-.
	(negative or: [ stream peekFor: $+ ]) ifFalse: [ ^ nil ].
	hour := self readDigits: 2.
	self expect: $:.
	minute := self readDigits: 2.
	(hour > 23 or: [ minute > 59 ]) ifTrue: [ self fail: 'Invalid time offset' ].
	offset := Duration minutes: hour * 60 + minute.
	^ negative
		  ifTrue: [ offset negated ]
		  ifFalse: [ offset ]
]

{ #category : 'tables' }
TOMLReader >> readPairInto: table [

	| pairStart valueStart |
	pairStart := stream position + 1.
	self readPathIn: table header: false then: [ :parent :key :start |
			self expect: $=.
			(parent includesKey: key) ifTrue: [ self fail: 'Duplicate key ' , key at: start ].
			self skipSpaces.
			valueStart := stream position + 1.
			parent at: key put: self readValue.
			document ifNotNil: [
					document
						record: (TOMLField new
								 from: pairStart
								 valueAt: valueStart
								 to: stream position
								 inline: table ~~ current)
						for: key
						in: parent ] ]
]

{ #category : 'keys' }
TOMLReader >> readPathIn: table header: header then: aBlock [

	| parent key start |
	parent := table.
	[
		self skipSpaces.
		start := stream position.
		key := self readKey.
		self skipSpaces.
		stream peekFor: $. ] whileTrue: [
			parent := self
				          descendIn: parent
				          key: key
				          header: header
				          at: start ].
	^ aBlock value: parent value: key value: start
]

{ #category : 'numbers' }
TOMLReader >> readPrefixedInteger [

	(stream peekFor: $x) ifTrue: [ ^ self readIntegerInBase: 16 ].
	(stream peekFor: $o) ifTrue: [ ^ self readIntegerInBase: 8 ].
	(stream peekFor: $b) ifTrue: [ ^ self readIntegerInBase: 2 ].
	^ nil
]

{ #category : 'strings' }
TOMLReader >> readStringAllowMultiline: allowMultiline [

	| quote multi |
	quote := stream next.
	multi := false.
	(stream peekFor: quote) ifTrue: [
			(allowMultiline and: [ stream peekFor: quote ]) ifFalse: [ ^ '' ].
			multi := true.
			self consumeNewline ].
	^ String streamContents: [ :out | self readStringOn: out quote: quote multiline: multi ]
]

{ #category : 'strings' }
TOMLReader >> readStringOn: out quote: quote multiline: multi [

	[ stream atEnd ] whileFalse: [
			(stream peekFor: quote)
				ifTrue: [
						multi ifFalse: [ ^ self ].
						(self finishMultilineOn: out quote: quote) ifTrue: [ ^ self ] ]
				ifFalse: [ self readCharacterOn: out quote: quote multiline: multi ] ].
	self fail: 'Unterminated string'
]

{ #category : 'dates and times' }
TOMLReader >> readTime [

	| hour minute second nanos |
	hour := self readDigits: 2.
	self expect: $:.
	minute := self readDigits: 2.
	second := nanos := 0.
	(stream peekFor: $:) ifTrue: [
			second := self readDigits: 2.
			(stream peekFor: $.) ifTrue: [ nanos := self readNanoseconds ] ].
	^ [
		  Time
			  hour: hour
			  minute: minute
			  second: second
			  nanoSecond: nanos ]
		  on: TimeError
		  do: [ :error | self fail: error messageText ]
]

{ #category : 'strings' }
TOMLReader >> readUnicode: count [

	| code |
	code := 0.
	count timesRepeat: [
			(self hasDigitInBase: 16) ifFalse: [ self fail: 'Expected hex digit' ].
			code := code * 16 + stream next digitValue ].
	(code > 16r10FFFF or: [ code between: 16rD800 and: 16rDFFF ]) ifTrue: [ self fail: 'Invalid Unicode scalar' ].
	^ Character value: code
]

{ #category : 'values' }
TOMLReader >> readValue [

	| char |
	stream atEnd ifTrue: [ self fail: 'Expected value' ].
	char := stream peek.
	('"''' includes: char) ifTrue: [ ^ self readStringAllowMultiline: true ].
	(stream peekFor: $[) ifTrue: [ ^ self readArray ].
	(stream peekFor: ${) ifTrue: [ ^ self readInlineTable ].
	char = $t ifTrue: [
			self expectWord: 'true'.
			^ true ].
	char = $f ifTrue: [
			self expectWord: 'false'.
			^ false ].
	^ self readNumberOrDateTime
]

{ #category : 'scanning' }
TOMLReader >> skipComment [

	(stream peekFor: $#) ifFalse: [ ^ self ].
	[ stream atEnd or: [ self atNewline ] ] whileFalse: [
			self checkCharacter.
			stream next ]
]

{ #category : 'scanning' }
TOMLReader >> skipLayout [

	[
		self skipSpaces.
		self skipComment.
		self skipLineEnd ] whileTrue
]

{ #category : 'scanning' }
TOMLReader >> skipLineEnd [
	"Consume a line break of the layout. Line breaks inside strings do not come here."

	^ self consumeNewline
]

{ #category : 'scanning' }
TOMLReader >> skipSeparator [

	self expect: $,
]

{ #category : 'scanning' }
TOMLReader >> skipSpaces [

	[ stream peek = Character space or: [ stream peek = Character tab ] ] whileTrue: [ stream next ]
]

{ #category : 'strings' }
TOMLReader >> startsContinuation [

	^ stream peek = Character space or: [ stream peek = Character tab or: [ self atNewline ] ]
]
