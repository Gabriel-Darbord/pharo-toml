"
One assignment in a source document. Indexes include both ends.

TOMLField new from: 1 valueAt: 5 to: 6 inline: false.
"
Class {
	#name : 'TOMLField',
	#superclass : 'Object',
	#instVars : [
		'start',
		'valueStart',
		'stop',
		'inline'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'initialization' }
TOMLField >> from: first valueAt: valueIndex to: last inline: isInline [

	start := first.
	valueStart := valueIndex.
	stop := last.
	inline := isInline
]

{ #category : 'editing' }
TOMLField >> removalRangesIn: document [

	inline ifFalse: [ ^ { (document linesFrom: start to: stop) } ].
	^ document inlineRangesFrom: start to: stop
]

{ #category : 'accessing' }
TOMLField >> valueRange [

	^ valueStart to: stop
]
