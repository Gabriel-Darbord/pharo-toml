Extension { #name : 'Boolean' }

{ #category : '*TOML' }
Boolean >> tomlWriteOn: aWriter [

	aWriter writeLiteral: self
]
