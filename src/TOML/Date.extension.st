Extension { #name : 'Date' }

{ #category : '*TOML' }
Date >> tomlWriteOn: aWriter [

	aWriter writeDate: self
]
