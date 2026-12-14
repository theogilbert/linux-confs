[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.Categorical](pandas.Categorical.md) » pandas.Categorical.dtype

# pandas.Categorical.dtype

## `property Categorical.dtype`

The `CategoricalDtype` for this instance.

**Examples**

```python
>>> cat = pd.Categorical(['a', 'b'], ordered=True)
>>> cat
['a', 'b']
Categories (2, object): ['a' < 'b']
>>> cat.dtype
CategoricalDtype(categories=['a', 'b'], ordered=True, categories_dtype=object)
```
