[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.ndim

# pandas.DataFrame.ndim

## `property DataFrame.ndim`

Return an int representing the number of axes / array dimensions.

Return 1 if Series. Otherwise return 2 if DataFrame.

> **See also**
>
> **`ndarray.ndim`**
>
> Number of array dimensions.

**Examples**

```python
>>> s = pd.Series({'a': 1, 'b': 2, 'c': 3})
>>> s.ndim
1
```

```python
>>> df = pd.DataFrame({'col1': [1, 2], 'col2': [3, 4]})
>>> df.ndim
2
```
