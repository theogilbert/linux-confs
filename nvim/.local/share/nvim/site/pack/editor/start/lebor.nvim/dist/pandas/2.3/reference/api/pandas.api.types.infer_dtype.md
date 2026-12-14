[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.infer_dtype

# pandas.api.types.infer_dtype

## `pandas.api.types.infer_dtype(value, skipna=True)`

Return a string label of the type of a scalar or list-like of values.

**Parameters:**

**value** : scalar, list, ndarray, or pandas type

**skipna** : bool, default True

Ignore NaN values when inferring the type.

**Returns:**

**str**

Describing the common type of the input data.

**Results can include:**

- **string**
- **bytes**
- **floating**
- **integer**
- **mixed-integer**
- **mixed-integer-float**
- **decimal**
- **complex**
- **categorical**
- **boolean**
- **datetime64**
- **datetime**
- **date**
- **timedelta64**
- **timedelta**
- **time**
- **period**
- **mixed**
- **unknown-array**

**Raises:**

**TypeError**

If ndarray-like but cannot infer the dtype

**Notes**

- ‘mixed’ is the catchall for anything that is not otherwise specialized
- ‘mixed-integer-float’ are floats and integers
- ‘mixed-integer’ are integers mixed with non-integers
- ‘unknown-array’ is the catchall for something that *is* an array (has a dtype attribute), but has a dtype unknown to pandas (e.g. external extension array)

**Examples**

```python
>>> from pandas.api.types import infer_dtype
>>> infer_dtype(['foo', 'bar'])
'string'
```

```python
>>> infer_dtype(['a', np.nan, 'b'], skipna=True)
'string'
```

```python
>>> infer_dtype(['a', np.nan, 'b'], skipna=False)
'mixed'
```

```python
>>> infer_dtype([b'foo', b'bar'])
'bytes'
```

```python
>>> infer_dtype([1, 2, 3])
'integer'
```

```python
>>> infer_dtype([1, 2, 3.5])
'mixed-integer-float'
```

```python
>>> infer_dtype([1.0, 2.0, 3.5])
'floating'
```

```python
>>> infer_dtype(['a', 1])
'mixed-integer'
```

```python
>>> from decimal import Decimal
>>> infer_dtype([Decimal(1), Decimal(2.0)])
'decimal'
```

```python
>>> infer_dtype([True, False])
'boolean'
```

```python
>>> infer_dtype([True, False, np.nan])
'boolean'
```

```python
>>> infer_dtype([pd.Timestamp('20130101')])
'datetime'
```

```python
>>> import datetime
>>> infer_dtype([datetime.date(2013, 1, 1)])
'date'
```

```python
>>> infer_dtype([np.datetime64('2013-01-01')])
'datetime64'
```

```python
>>> infer_dtype([datetime.timedelta(0, 1, 1)])
'timedelta'
```

```python
>>> infer_dtype(pd.Series(list('aabc')).astype('category'))
'categorical'
```
