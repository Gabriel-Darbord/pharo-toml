"
I check unified diffs against the exact text that the patch command reads.

TOMLDiffTest suite run.
"
Class {
	#name : 'TOMLDiffTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'asserting' }
TOMLDiffTest >> diff: aString with: replacements gives: lines [

	self
		assert: ((TOMLDiff source: aString replacements: replacements) textFor: 'f')
		equals: (self lines: #( '--- a/f' '+++ b/f' ) , lines , #( '' ))
]

{ #category : 'private' }
TOMLDiffTest >> lines: strings [

	^ String lf join: strings
]

{ #category : 'tests' }
TOMLDiffTest >> testCarriageReturnIsPartOfTheLine [

	self diff: 'a' , String crlf with: { ((2 to: 3) -> String lf) } gives: {
			'@@ -1,1 +1,1 @@'.
			('-a' , String cr).
			'+a' }
]

{ #category : 'tests' }
TOMLDiffTest >> testChangeOneLineWithContext [

	self
		diff: (self lines: #( '1' '2' '3' '4' '5' '6' '7' '8' '9' '' ))
		with: { ((9 to: 9) -> 'five') }
		gives: #( '@@ -2,7 +2,7 @@' ' 2' ' 3' ' 4' '-5' '+five' ' 6' ' 7' ' 8' )
]

{ #category : 'tests' }
TOMLDiffTest >> testDistantChangesHaveTheirOwnHunk [

	| source |
	source := self lines: ((1 to: 9) collect: #printString) , #( '' ).
	self
		diff: source
		with: {
				((1 to: 2) -> '').
				((17 to: 17) -> 'nine') }
		gives: #( '@@ -1,4 +1,3 @@' '-1' ' 2' ' 3' ' 4' '@@ -6,4 +5,4 @@' ' 6' ' 7' ' 8' '-9' '+nine' ).
	self
		diff: source
		with: {
				((1 to: 2) -> '').
				((15 to: 15) -> 'eight') }
		gives: #( '@@ -1,9 +1,8 @@' '-1' ' 2' ' 3' ' 4' ' 5' ' 6' ' 7' '-8' '+eight' ' 9' )
]

{ #category : 'tests' }
TOMLDiffTest >> testEmptySides [

	self diff: (self lines: #( '' '' )) with: { ((1 to: 1) -> '') } gives: #( '@@ -1,1 +0,0 @@' '-' ).
	self diff: '' with: { ((1 to: 0) -> (self lines: #( 'a' '' ))) } gives: #( '@@ -0,0 +1,1 @@' '+a' )
]

{ #category : 'tests' }
TOMLDiffTest >> testInsertBlankLine [

	self diff: (self lines: #( 'a' 'b' '' )) with: { ((3 to: 2) -> String lf) } gives: #( '@@ -1,2 +1,3 @@' ' a' '+' ' b' )
]

{ #category : 'tests' }
TOMLDiffTest >> testMissingLastLineEnding [

	self diff: 'a' with: { ((2 to: 1) -> String lf) } gives: #( '@@ -1,1 +1,1 @@' '-a' '\ No newline at end of file'
	   '+a' ).
	self
		diff: (self lines: #( 'a' '' ))
		with: { ((2 to: 2) -> '') }
		gives: #( '@@ -1,1 +1,1 @@' '-a' '+a' '\ No newline at end of file' )
]

{ #category : 'tests' }
TOMLDiffTest >> testNameWithSpace [
	"The tab tells patch where the name ends."

	| text |
	text := (TOMLDiff source: 'a' replacements: { ((1 to: 1) -> 'b') }) textFor: 'my file'.
	self assert: (text lines first: 2) equals: {
			('--- a/my file' , String tab).
			('+++ b/my file' , String tab) }
]

{ #category : 'tests' }
TOMLDiffTest >> testNoChange [

	self assert: ((TOMLDiff source: 'a' replacements: #(  )) textFor: 'f') equals: ''
]
