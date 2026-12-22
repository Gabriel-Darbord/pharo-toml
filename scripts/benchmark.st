| large deep |
large := String streamContents: [ :out |
	1 to: 50000 do: [ :i |
		out nextPutAll: 'key'; print: i; nextPutAll: ' = '; print: i; lf ] ].
deep := 'key=', (String new: 2000 withAll: $[), '1', (String new: 2000 withAll: $]).
{ large. deep } do: [ :text |
	| read times |
	read := [ TOMLReader parse: text ].
	8 timesRepeat: read.
	times := (1 to: 7) collect: [ :i |
		| start |
		start := Time microsecondClockValue.
		read value.
		Time microsecondClockValue - start ].
	Stdio stdout print: text size; nextPutAll: ' characters, median microseconds ';
		print: (times sorted at: 4); lf ].
