"
A calendar date and wall-clock time with no associated offset or time zone.

TOMLLocalDateTime date: Date today time: Time now.
"
Class {
	#name : 'TOMLLocalDateTime',
	#superclass : 'Object',
	#instVars : [
		'date',
		'time'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'instance creation' }
TOMLLocalDateTime class >> date: aDate time: aTime [

	^ self new initializeDate: aDate time: aTime
]

{ #category : 'initialization' }
TOMLLocalDateTime >> initializeDate: aDate time: aTime [

	date := aDate.
	time := aTime
]

{ #category : 'accessing' }
TOMLLocalDateTime >> date [

	^ date
]

{ #category : 'accessing' }
TOMLLocalDateTime >> time [

	^ time
]

{ #category : 'comparing' }
TOMLLocalDateTime >> = other [

	^ self class = other class and: [
		  date = other date and: [ time = other time ] ]
]

{ #category : 'comparing' }
TOMLLocalDateTime >> hash [

	^ date hash bitXor: time hash
]
