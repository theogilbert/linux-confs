[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.ClosedFileError

# pandas.errors.ClosedFileError

## `exception pandas.errors.ClosedFileError`

Exception is raised when trying to perform an operation on a closed HDFStore file.

**Examples**

```python
>>> store = pd.HDFStore('my-store', 'a')
>>> store.close()
>>> store.keys()
... # ClosedFileError: my-store file is not open!
```
