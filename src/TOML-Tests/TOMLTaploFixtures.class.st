"
I translate the formatter tests of Taplo, written in Rust, to the methods of TOMLTaploFormatterTest.

fixtures := TOMLTaploFixtures on: 'formatter.rs' asFileReference contents.
fixtures differences. ""names of the tests that differ from the file""
fixtures compile. ""write them again""

I read only the forms this file uses: raw strings, options with literal values and one assertion at the end. Anything else is an error, so a new version of the file cannot lose a case silently.
"
Class {
	#name : 'TOMLTaploFixtures',
	#superclass : 'Object',
	#instVars : [
		'source'
	],
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'instance creation' }
TOMLTaploFixtures class >> on: aString [

	^ self new
		  source: aString withUnixLineEndings;
		  yourself
]

{ #category : 'reading' }
TOMLTaploFixtures >> after: prefix in: body [

	| index |
	index := body findString: prefix.
	index = 0 ifTrue: [ self error: 'Expected ' , prefix ].
	^ index + prefix size
]

{ #category : 'generating' }
TOMLTaploFixtures >> compile [
	"Replace all generated tests."

	self testClass selectors do: [ :each | (self isGenerated: each) ifTrue: [ self testClass removeSelector: each ] ].
	self methodSources keysAndValuesDo: [ :selector :code | self testClass compile: code withInternalLineEndings classified: 'tests' ]
]

{ #category : 'generating' }
TOMLTaploFixtures >> differences [
	"Answer the selectors that are missing, extra or different."

	| wanted actual |
	wanted := self methodSources.
	actual := self testClass selectors select: [ :each | self isGenerated: each ].
	^ (wanted keys reject: [ :each |
		   (self testClass includesSelector: each) and: [ (self testClass >> each) sourceCode withUnixLineEndings = (wanted at: each) ] ])
		  asSet , (actual copyWithoutAll: wanted keys)
]

{ #category : 'reading' }
TOMLTaploFixtures >> functionsDo: aBlock [

	| marker start next |
	marker := '#[test]' , String lf , 'fn '.
	start := source findString: marker.
	[ start > 0 ] whileTrue: [
			| body |
			next := source findString: marker startingAt: start + 1.
			body := source copyFrom: start + marker size to: (next = 0
					         ifTrue: [ source size ]
					         ifFalse: [ next - 1 ]).
			aBlock value: (body copyUpTo: $() value: body.
			start := next ]
]

{ #category : 'private' }
TOMLTaploFixtures >> isGenerated: selector [

	^ selector beginsWith: 'test'
]

{ #category : 'reading' }
TOMLTaploFixtures >> literalAt: index in: body [
	"Answer the raw string that starts here."

	| stop |
	stop := body findString: '"#' startingAt: index + 3.
	^ body copyFrom: index + 3 to: stop - 1
]

{ #category : 'generating' }
TOMLTaploFixtures >> methodFor: name selector: selector body: body [

	| input expected options message |
	input := self textAt: (self after: 'formatter::format(' in: body) in: body.
	expected := self textAt: (self after: 'assert_format!(' in: body) in: body.
	options := self optionsIn: body.
	message := (options anySatisfy: [ :each | each key beginsWith: 'reorder_' ])
		           ifTrue: [ 'refuseToReorderTo:' ]
		           ifFalse: [ 'gives:' ].
	^ String streamContents: [ :out |
			  out
				  nextPutAll: selector;
				  lf;
				  tab;
				  nextPut: $";
				  nextPutAll: name;
				  nextPut: $";
				  lf;
				  lf;
				  nextPutAll: '	self';
				  lf;
				  nextPutAll: '		format: ';
				  print: input;
				  lf;
				  nextPutAll: '		with: '.
			  self writeOptions: options on: out.
			  out
				  lf;
				  tab;
				  tab;
				  nextPutAll: message;
				  space;
				  print: expected ]
]

{ #category : 'generating' }
TOMLTaploFixtures >> methodSources [
	"Answer an ordered dictionary from selectors to source code. Two Rust names can give the same selector."

	| sources |
	sources := OrderedDictionary new.
	self functionsDo: [ :name :body |
			| selector |
			selector := self selectorFor: name.
			(sources includesKey: selector) ifTrue: [ selector := (selector , 'Again') asSymbol ].
			sources at: selector put: (self methodFor: name selector: selector body: body) ].
	^ sources
]

{ #category : 'reading' }
TOMLTaploFixtures >> optionsIn: body [
	"Answer associations from option names to values. The default options have no braces."

	| code start |
	code := self withoutLiterals: body.
	start := code findString: 'Options {'.
	start = 0 ifTrue: [ ^ #(  ) ].
	^ ((code copyFrom: start + 9 to: (code indexOf: $} startingAt: start) - 1) lines
		   collect: #trimBoth
		   thenSelect: [ :line | line isNotEmpty and: [ (line beginsWith: '..') not ] ]) collect: [ :line |
		  (line copyUpTo: $:) -> (self valueOf: (line copyAfter: $:) trimBoth) ]
]

{ #category : 'private' }
TOMLTaploFixtures >> selectorFor: name [

	| words |
	words := name substrings: '_'.
	words first = 'test' ifTrue: [ words := words allButFirst ].
	^ ('test' , ('' join: (words collect: #capitalized))) asSymbol
]

{ #category : 'initialization' }
TOMLTaploFixtures >> source: aString [

	source := aString
]

{ #category : 'private' }
TOMLTaploFixtures >> testClass [

	^ TOMLTaploFormatterTest
]

{ #category : 'reading' }
TOMLTaploFixtures >> textAt: index in: body [
	"Answer the raw string at this place, or the one of the variable named here."

	| start name |
	start := index.
	[ (body at: start) isSeparator ] whileTrue: [ start := start + 1 ].
	(body indexOfSubCollection: 'r#"' startingAt: start) = start ifTrue: [ ^ self literalAt: start in: body ].
	name := (body copyFrom: start to: body size) copyUpTo: $,.
	^ self literalAt: (self after: 'let ' , name , ' = ' in: body) in: body
]

{ #category : 'reading' }
TOMLTaploFixtures >> valueOf: code [
	"Answer the text of a boolean, a number or a string."

	| text |
	((code beginsWith: '"') and: [ code endsWith: '".into(),' ]) ifTrue: [ ^ code copyFrom: 2 to: code size - 9 ].
	text := code allButLast.
	((#( 'true' 'false' ) includes: text) or: [ text allSatisfy: #isDigit ]) ifTrue: [ ^ text ].
	self error: 'Unknown option value ' , code
]

{ #category : 'reading' }
TOMLTaploFixtures >> withoutLiterals: body [

	| code |
	code := body.
	[ code includesSubstring: 'r#"' ] whileTrue: [
			| start |
			start := code findString: 'r#"'.
			code := (code first: start - 1) , (code allButFirst: (code findString: '"#' startingAt: start + 3) + 1) ].
	^ code
]

{ #category : 'generating' }
TOMLTaploFixtures >> writeOptions: options on: out [

	options ifEmpty: [ ^ out nextPutAll: '{  }' ].
	out nextPutAll: '{ '.
	options
		do: [ :each |
				out
					nextPut: $(;
					print: each key;
					nextPutAll: ' -> ';
					print: each value;
					nextPut: $) ]
		separatedBy: [ out nextPutAll: '. ' ].
	out nextPutAll: ' }'
]
