[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.is_scalar

# pandas.api.types.is_scalar

## `pandas.api.types.is_scalar(val)`

Return True if given object is scalar.

**Parameters:**

**val** : object

This includes:

- numpy array scalar (e.g. np.int64)
- Python builtin numerics
- Python builtin byte arrays and strings
- None
- datetime.datetime
- datetime.timedelta
- Period
- decimal.Decimal
- Interval
- DateOffset
- Fraction
- Number.

**Returns:**

**bool**

Return True if given object is scalar.

**Examples**

```python
>>> import datetime
>>> dt = datetime.datetime(2018, 10, 3)
>>> pd.api.types.is_scalar(dt)
True
```

```python
>>> pd.api.types.is_scalar([2, 3])
False
```

```python
>>> pd.api.types.is_scalar({0: 1, 2: 3})
False
```

```python
>>> pd.api.types.is_scalar((0, 2))
False
```

pandas supports PEP 3141 numbers:

```python
>>> from fractions import Fraction
>>> pd.api.types.is_scalar(Fraction(3, 5))
True
```
