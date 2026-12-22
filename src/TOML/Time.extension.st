Extension { #name : 'Time' }

{ #category : '*TOML' }
Time >> tomlWriteOn: aWriter [

	aWriter writeTime: self
]
