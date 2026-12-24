"Compare the methods of TOMLTaploFormatterTest with the tests of Taplo in formatter.rs. To write them again, see docs/testing.md."
| fixtures differences |
fixtures := TOMLTaploFixtures on: 'formatter.rs' asFileReference contents.
differences := fixtures differences.
differences ifNotEmpty: [ Error signal: 'These tests differ from formatter.rs: ' , differences asArray printString ].
Stdio stdout print: fixtures methodSources size; nextPutAll: ' tests are the same as in formatter.rs'; lf.
