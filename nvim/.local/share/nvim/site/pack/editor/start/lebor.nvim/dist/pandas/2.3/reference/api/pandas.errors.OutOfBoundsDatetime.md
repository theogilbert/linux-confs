[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.OutOfBoundsDatetime

# pandas.errors.OutOfBoundsDatetime

## `exception pandas.errors.OutOfBoundsDatetime`

Raised when the datetime is outside the range that can be represented.

**Examples**

```python
>>> pd.to_datetime("08335394550")
Traceback (most recent call last):
OutOfBoundsDatetime: Parsing "08335394550" to datetime overflows,
at position 0
```
