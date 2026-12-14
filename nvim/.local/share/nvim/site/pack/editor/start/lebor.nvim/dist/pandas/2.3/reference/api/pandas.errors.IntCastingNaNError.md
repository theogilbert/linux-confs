[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.IntCastingNaNError

# pandas.errors.IntCastingNaNError

## `exception pandas.errors.IntCastingNaNError`

Exception raised when converting (`astype`) an array with NaN to an integer type.

**Examples**

```python
>>> pd.DataFrame(np.array([[1, np.nan], [2, 3]]), dtype="i8")
Traceback (most recent call last):
IntCastingNaNError: Cannot convert non-finite values (NA or inf) to integer
```
