"
I check the selection of lines and tables, and the application of previews to a document.

TOMLFormatPreviewTest suite run.
"
Class {
	#name : 'TOMLFormatPreviewTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'asserting' }
TOMLFormatPreviewTest >> assertAt: path selects: lines [

	| preview |
	preview := TOMLFormatter new preview: self manifest at: path.
	self
		assert: ((self manifest copyFrom: preview range first to: preview range last) trimRight: [ :each | each = Character lf ])
		equals: (self lines: lines).
	self assertOutsideStays: preview
]

{ #category : 'asserting' }
TOMLFormatPreviewTest >> assertOutsideStays: preview [

	| source contents |
	source := preview source.
	contents := preview contents.
	self assert: (contents first: preview resultRange first - 1) equals: (source first: preview range first - 1).
	self assert: (contents allButFirst: preview resultRange last) equals: (source allButFirst: preview range last)
]

{ #category : 'private' }
TOMLFormatPreviewTest >> lines: strings [

	^ String lf join: strings
]

{ #category : 'fixtures' }
TOMLFormatPreviewTest >> manifest [

	^ self lines:
		  #( '# top' 'name="x"' '' '# about a' '[a]# one' 'k=1 # k' 'long=2' 'e={u=1,v=[1,' ' 2]}' '' '# about first t'
		     '[[t]]' 'x=1' '' '[[t]]' 'x=1' 'd.p=1' 'other=2' 'd.q=3' '[t.sub]' 'y=[ ]' )
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testApplySeveralPreviews [

	| doc formatter |
	doc := TOMLDocument fromString: self manifest.
	formatter := TOMLFormatter new.
	doc applyAll: {
			(formatter preview: self manifest at: #( t 1 )).
			(formatter preview: self manifest at: #( name )) }.
	self assert: (doc contents includesSubstring: 'name = "x"').
	self assert: (doc contents indexOfSubCollection: 'x = 1') < (doc contents indexOfSubCollection: 'x=1').
	self assert: (doc contents includesSubstring: 'long=2')
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testChangedValuesAreRefused [
	"A preview is only positions and text. Applying it compares the documents again."

	| doc source |
	source := self lines: #( 'a=[1,2] # a' 'b=2' '' ).
	doc := TOMLDocument fromString: source.
	{
		((4 to: 6) -> '2,1').
		((9 to: 12) -> '').
		((9 to: 11) -> '#').
		((15 to: 15) -> '3').
		((3 to: 3) -> '{').
		((8 to: 8) -> String lf) } do: [ :change |
			self
				should: [ doc apply: (TOMLFormatPreview source: source range: (1 to: source size) replacements: { change }) ]
				raise: TOMLFormatError.
			self assert: doc contents equals: source ]
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testDottedTableSelectsItsEntries [

	self assertAt: #( t 2 d ) selects: #( 'd.p=1' 'other=2' 'd.q=3' )
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testFormatAfterDeletion [

	| doc |
	doc := TOMLDocument fromString: (self lines: #( '[a]' 'long_key=1 # l' 'k=1 # k' '[b]' 'x=1' '' )).
	doc remove: #( a long_key ).
	doc formatAt: #( a ).
	self assert: doc contents equals: (self lines: #( '[a]' 'k = 1 # k' '[b]' 'x=1' '' ))
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testFormatAfterInsert [
	"Change one setting, then its table. The rest of the file stays the same."

	| doc |
	doc := TOMLDocument fromString: (self lines: #( '[a]' 'k=1 # k' '' '[b]   # keep' 'x=[ 1 ]' '' )).
	doc at: #( a longer ) put: 2.
	doc formatAt: #( a ).
	self assert: doc contents equals: (self lines: #( '[a]' 'longer = 2' 'k = 1      # k' '' '[b]   # keep' 'x=[ 1 ]' '' )).
	self assert: (doc at: #( a longer )) equals: 2
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testFormatAfterRename [

	| doc |
	doc := TOMLDocument fromString: (self lines: #( '[a]' 'old=[1,2]' 'z=1 # z' '[b]' 'x=1' '' )).
	doc at: #( a new ) put: (doc at: #( a old )).
	doc remove: #( a old ).
	doc formatAt: #( a ).
	self assert: doc contents equals: (self lines: #( '[a]' 'new = [1, 2]' 'z = 1        # z' '[b]' 'x=1' '' ))
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testFormatWholeDocument [

	| doc |
	doc := TOMLDocument fromString: self manifest.
	doc format.
	self assert: doc contents equals: (TOMLFormatter new format: self manifest).
	doc at: #( a k ) put: 5.
	self assert: (doc contents includesSubstring: 'k = 5                     # k')
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testIntervalGrowsToWholeValue [

	| source preview |
	source := self lines: #( 'a=1' 'b=[1,' '2, 3' ']' 'c=3' '' ).
	preview := TOMLFormatter new preview: source from: 11 to: 11.
	self assert: preview range equals: (5 to: 17).
	self assert: preview contents equals: (self lines: #( 'a=1' 'b = [1, 2, 3]' 'c=3' '' )).
	self assert: preview resultRange equals: (5 to: 18)
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testIntervalLimits [

	| source formatter |
	source := self lines: #( 'a=1' 'b=2' 'c=3' ).
	formatter := TOMLFormatter new.
	self assert: (formatter preview: source from: 5 to: 4) contents equals: (self lines: #( 'a=1' 'b = 2' 'c=3' )).
	self assert: (formatter preview: source from: 1 to: 5) contents equals: (self lines: #( 'a = 1' 'b = 2' 'c=3' )).
	self assert: (formatter preview: source from: 11 to: 11) contents equals: (self lines: #( 'a=1' 'b=2' 'c = 3' '' )).
	self assert: (formatter preview: source from: 1 to: source size) contents equals: (formatter format: source).
	self should: [ formatter preview: source from: 1 to: 12 ] raise: SubscriptOutOfBounds.
	self should: [ formatter preview: source from: 0 to: 1 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testOverlappingPreviewsAreRefused [

	| doc formatter |
	doc := TOMLDocument fromString: self manifest.
	formatter := TOMLFormatter new.
	self
		should: [
				doc applyAll: {
						(formatter preview: self manifest at: #( a )).
						(formatter preview: self manifest at: #( a k )) } ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'same place'
		description: 'Both change the same line'.
	self assert: doc contents equals: self manifest
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testPathIntoValueSelectsEntry [

	self assertAt: #( a e v 2 ) selects: #( 'e={u=1,v=[1,' ' 2]}' ).
	self assertAt: #( a e u ) selects: #( 'e={u=1,v=[1,' ' 2]}' )
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testPathWithoutLines [

	self
		should: [ TOMLFormatter new preview: self manifest at: #( t ) ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'index'
		description: 'An array of tables needs an index'.
	self
		should: [ TOMLFormatter new preview: '[a.b]' at: #( a ) ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'no line'
		description: 'Only a header names this table'.
	self should: [ TOMLFormatter new preview: self manifest at: #( missing ) ] raise: KeyNotFound.
	self assert: (TOMLFormatter new preview: '[a]' at: #(  )) isClean
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testRandomChanges [
	"The longer comparison with another decoder is in scripts/format-cases.st."

	1 to: 200 do: [ :seed |
			| change preview |
			change := TOMLRandomChange seed: seed.
			preview := change preview.
			self assert: (TOMLReader parse: preview contents) printString equals: (TOMLReader parse: preview source) printString.
			self assert: (preview contents first: preview range first - 1) equals: (preview source first: preview range first - 1).
			self assert: (preview contents allButFirst: preview resultRange last) equals: (preview source allButFirst: preview range last).
			self assert: (change previewAgain: preview) isClean ]
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testRandomSelections [
	"Only the selected lines change, and a second format of the same lines changes nothing."

	1 to: 150 do: [ :seed |
			| random source first preview result |
			random := Random seed: seed.
			source := (TOMLRandomDocument seed: seed) contents.
			source ifNotEmpty: [
					first := random nextInteger: source size.
					preview := TOMLFormatter new preview: source from: first to: (first + (random nextInteger: 80) min: source size).
					self assertOutsideStays: preview.
					result := preview resultRange.
					self assert: (TOMLFormatter new preview: preview contents from: result first to: result last) isClean ] ]
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testReplacementsAreOrderedAndSmall [

	| preview |
	preview := TOMLFormatter new preview: (self lines: #( 'a=1' 'b  =  2' )).
	self assert: preview replacements asArray equals: {
			((2 to: 2) -> ' = ').
			((7 to: 9) -> '=').
			((12 to: 11) -> String lf) }.
	self assert: preview firstChange equals: 1 @ 2.
	self assert: (TOMLFormatter new preview: 'a = 1' , String lf) firstChange isNil
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testSelectByPath [

	self assertAt: #(  ) selects: #( '# top' 'name="x"' ).
	self assertAt: #( name ) selects: #( 'name="x"' ).
	self assertAt: #( t 1 ) selects: #( '# about first t' '[[t]]' 'x=1' ).
	self assertAt: #( t 2 ) selects: #( '[[t]]' 'x=1' 'd.p=1' 'other=2' 'd.q=3' ).
	self assertAt: #( t 2 sub ) selects: #( '[t.sub]' 'y=[ ]' ).
	self assertAt: #( t 2 other ) selects: #( 'other=2' )
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testSelectTable [

	| preview |
	preview := TOMLFormatter new preview: self manifest at: #( a ).
	self
		assert: (self manifest copyFrom: preview range first to: preview range last)
		equals: (self lines: #( '# about a' '[a]# one' 'k=1 # k' 'long=2' 'e={u=1,v=[1,' ' 2]}' '' )).
	self
		assert: (preview contents copyFrom: preview resultRange first to: preview resultRange last)
		equals: (self lines: #( '# about a' '[a] # one' 'k = 1                     # k' 'long = 2' 'e = { u = 1, v = [1, 2] }'
			    '' )).
	self assertOutsideStays: preview
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testSelectionAlignsWithItsNeighbours [

	| source |
	source := self lines: #( 'a=1 # a' 'long = 2 # b' '' ).
	self
		assert: (TOMLFormatter new preview: source from: 1 to: 1) contents
		equals: (self lines: #( 'a = 1    # a' 'long = 2 # b' '' ))
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testSelectionBeforeRemovedLastLines [
	"The entry is selected without the blank lines at the end. They stay, but they must not stop a change in the entry."

	| formatter source preview |
	formatter := TOMLFormatter new.
	formatter style trailingNewline: false.
	source := self lines: #( 'a=[ 1,2 ]' '' '' ).
	preview := formatter preview: source at: #(  ).
	self assert: preview contents equals: (self lines: #( 'a = [1, 2]' '' '' )).
	self assert: (formatter preview: preview contents at: #(  )) isClean.
	self assert: (formatter preview: source from: 1 to: 3) contents equals: preview contents.
	self assert: (formatter preview: source from: 1 to: source size) contents equals: 'a = [1, 2]'.
	self
		assert: (formatter preview: (self lines: #( 'a = [1 # x' '' ',]' '' '' )) at: #(  )) contents
		equals: (self lines: #( 'a = [' '  1, # x' '' ']' '' '' ))
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testSelectionKeepsIndentationOfItsTable [

	| formatter |
	formatter := TOMLFormatter new.
	formatter style indentTables: true.
	self
		assert: (formatter preview: (self lines: #( '[a]' 'x=1' '[a.b]' 'y=1' '' )) at: #( a b )) contents
		equals: (self lines: #( '[a]' 'x=1' '  [a.b]' '  y = 1' '' ))
]

{ #category : 'tests' }
TOMLFormatPreviewTest >> testStalePreviewIsRefused [

	| doc preview before |
	doc := TOMLDocument fromString: self manifest.
	preview := TOMLFormatter new preview: self manifest at: #( a ).
	doc at: #( name ) put: 'y'.
	before := doc contents.
	self
		should: [ doc apply: preview ]
		raise: TOMLFormatError
		whoseDescriptionIncludes: 'changed after'
		description: 'The preview is stale'.
	self assert: doc contents equals: before
]
