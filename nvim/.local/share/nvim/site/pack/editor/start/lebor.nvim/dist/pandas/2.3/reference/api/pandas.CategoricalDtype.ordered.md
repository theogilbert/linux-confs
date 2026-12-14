[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » [pandas.CategoricalDtype](pandas.CategoricalDtype.md) » pandas.CategoricalDtype.ordered

# pandas.CategoricalDtype.ordered

## `property CategoricalDtype.ordered`

Whether the categories have an ordered relationship.

**Examples**

```python
>>> cat_type = pd.CategoricalDtype(categories=['a', 'b'], ordered=True)
>>> cat_type.ordered
True
```

```python
>>> cat_type = pd.CategoricalDtype(categories=['a', 'b'], ordered=False)
>>> cat_type.ordered
False
```
