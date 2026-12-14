[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.CategoricalDtype](pandas.CategoricalDtype.md) » pandas.CategoricalDtype.categories

# pandas.CategoricalDtype.categories

## `property CategoricalDtype.categories`

An `Index` containing the unique categories allowed.

**Examples**

```python
>>> cat_type = pd.CategoricalDtype(categories=['a', 'b'], ordered=True)
>>> cat_type.categories
Index(['a', 'b'], dtype='object')
```
