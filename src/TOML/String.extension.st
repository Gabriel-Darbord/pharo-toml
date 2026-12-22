Extension { #name : 'String' }

{ #category : '*TOML' }
String >> tomlWriteOn: aWriter [

	aWriter writeString: self
]
