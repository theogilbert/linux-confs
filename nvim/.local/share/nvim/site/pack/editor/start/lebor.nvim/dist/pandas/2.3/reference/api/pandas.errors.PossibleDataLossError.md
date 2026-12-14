[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.PossibleDataLossError

# pandas.errors.PossibleDataLossError

## `exception pandas.errors.PossibleDataLossError`

Exception raised when trying to open a HDFStore file when already opened.

**Examples**

```python
>>> store = pd.HDFStore('my-store', 'a')
>>> store.open("w")
... # PossibleDataLossError: Re-opening the file [my-store] with mode [a]...
```
