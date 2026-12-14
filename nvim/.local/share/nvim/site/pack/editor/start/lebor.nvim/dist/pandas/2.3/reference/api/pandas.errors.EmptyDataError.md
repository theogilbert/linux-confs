[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.EmptyDataError

# pandas.errors.EmptyDataError

## `exception pandas.errors.EmptyDataError`

Exception raised in `pd.read_csv` when empty data or header is encountered.

**Examples**

```python
>>> from io import StringIO
>>> empty = StringIO()
>>> pd.read_csv(empty)
Traceback (most recent call last):
EmptyDataError: No columns to parse from file
```
