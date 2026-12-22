Extension { #name : 'Collection' }

{ #category : '*TOML' }
Collection >> tomlWriteOn: aWriter [

	aWriter writeCollection: self
]
