Extension { #name : 'Float' }

{ #category : '*TOML' }
Float >> tomlWriteOn: aWriter [

	aWriter writeFloat: self
]
