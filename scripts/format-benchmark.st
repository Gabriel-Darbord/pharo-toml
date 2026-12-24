"Time and allocation of a preview. Every input comes in three sizes: a cost that grows faster than the input shows in the last columns."
| repeat manifest inputs median report |
repeat := [ :count :aBlock | String streamContents: [ :out | 1 to: count do: [ :i | aBlock value: out value: i ] ] ].
manifest := [ :count |
	'[package]
name = "demo"
version="1.0.0"

' withUnixLineEndings , (repeat value: count value: [ :out :i |
		out
			nextPutAll: '[dependencies.lib';
			print: i;
			nextPut: $];
			lf;
			nextPutAll: 'version="1.0" # pinned';
			lf;
			nextPutAll: 'features=["a","b"]';
			lf;
			nextPutAll: 'optional = true';
			lf;
			lf ]) ].
inputs := OrderedDictionary new.
inputs at: 'manifest, tables' put: #( 1000 2000 4000 ) -> manifest.
inputs at: 'one array on one line, items' put: #( 5000 10000 20000 ) -> [ :count |
	'a=[' , (repeat value: count value: [ :out :i | out print: i; nextPut: $, ]) , ']' , String lf ].
inputs at: 'one string on one line, characters' put: #( 100000 200000 400000 ) -> [ :count |
	'a="' , (String new: count withAll: $x) , '"' , String lf ].
inputs at: 'adjacent comments, lines' put: #( 5000 10000 20000 ) -> [ :count |
	(repeat value: count value: [ :out :i | out nextPutAll: '# note'; lf ]) , 'a=1' , String lf ].
inputs at: 'comments in an array, items' put: #( 5000 10000 20000 ) -> [ :count |
	'a=[' , String lf , (repeat value: count value: [ :out :i | out nextPutAll: '1, # note'; lf ]) , ']' , String lf ].
inputs at: 'one group of entries, lines' put: #( 5000 10000 20000 ) -> [ :count |
	repeat value: count value: [ :out :i | out nextPut: $k; print: i; nextPutAll: '=1 # c'; lf ] ].
inputs at: 'nested arrays, levels' put: #( 500 1000 2000 ) -> [ :count |
	'a=' , (String new: count withAll: $[) , '1' , (String new: count withAll: $]) , String lf ].
median := [ :aBlock |
	2 timesRepeat: aBlock.
	((1 to: 5) collect: [ :i |
		| start |
		start := Time microsecondClockValue.
		aBlock value.
		Time microsecondClockValue - start ]) sorted at: 3 ].
report := [ :name :text :aBlock |
	| time before bytes result |
	time := median value: aBlock.
	before := Smalltalk vm parameterAt: 34.
	result := aBlock value.
	bytes := (Smalltalk vm parameterAt: 34) - before.
	Stdio stdout
		nextPutAll: name;
		nextPutAll: ' | ';
		print: text size;
		nextPutAll: ' | ';
		print: result contents size;
		nextPutAll: ' | ';
		nextPutAll: (time / 1000 printShowingDecimalPlaces: 1);
		nextPutAll: ' | ';
		nextPutAll: (text size / (time max: 1) printShowingDecimalPlaces: 2);
		nextPutAll: ' | ';
		print: bytes // text size;
		lf ].
Stdio stdout nextPutAll: 'Input | Characters | After formatting | Milliseconds | Million characters per second | Bytes allocated per character'; lf.
inputs keysAndValuesDo: [ :name :each |
	each key do: [ :count |
		| text |
		text := each value value: count.
		report value: name , ' ' , count asString value: text value: [ TOMLFormatter new preview: text ] ] ].
#( 1000 2000 4000 ) do: [ :count |
	| text document |
	text := manifest value: count.
	document := TOMLDocument fromString: text.
	report value: 'one table of ' , count asString value: text value: [ TOMLFormatter new previewDocument: document at: #( 'dependencies' 'lib500' ) ] ].
