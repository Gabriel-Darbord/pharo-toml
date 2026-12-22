Extension { #name : 'Integer' }

{ #category : '*TOML' }
Integer >> tomlWriteOn: aWriter [

	aWriter writeLiteral: self
]
