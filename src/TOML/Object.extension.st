Extension { #name : 'Object' }

{ #category : '*TOML' }
Object >> tomlWriteOn: aWriter [

	aWriter fail: 'Unsupported value of class ' , self class name
]
