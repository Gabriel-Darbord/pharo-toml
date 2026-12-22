Extension { #name : 'DateAndTime' }

{ #category : '*TOML' }
DateAndTime >> tomlWriteOn: aWriter [

	aWriter writeDateAndTime: self
]
