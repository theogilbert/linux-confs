[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.cat.remove_unused_categories

# pandas.Series.cat.remove_unused_categories

## `Series.cat.remove_unused_categories(*args, **kwargs)`

Remove categories which are not used.

**Returns:**

**Categorical**

Categorical with unused categories dropped.

> **See also**
>
> **[`rename_categories`](pandas.Series.cat.rename_categories.md#pandas.Series.cat.rename_categories)**
>
> Rename categories.
>
> **[`reorder_categories`](pandas.Series.cat.reorder_categories.md#pandas.Series.cat.reorder_categories)**
>
> Reorder categories.
>
> **[`add_categories`](pandas.Series.cat.add_categories.md#pandas.Series.cat.add_categories)**
>
> Add new categories.
>
> **[`remove_categories`](pandas.Series.cat.remove_categories.md#pandas.Series.cat.remove_categories)**
>
> Remove the specified categories.
>
> **[`set_categories`](pandas.Series.cat.set_categories.md#pandas.Series.cat.set_categories)**
>
> Set the categories to the specified ones.

**Examples**

```python
>>> c = pd.Categorical(['a', 'c', 'b', 'c', 'd'])
>>> c
['a', 'c', 'b', 'c', 'd']
Categories (4, object): ['a', 'b', 'c', 'd']
```

```python
>>> c[2] = 'a'
>>> c[4] = 'c'
>>> c
['a', 'c', 'a', 'c', 'c']
Categories (4, object): ['a', 'b', 'c', 'd']
```

```python
>>> c.remove_unused_categories()
['a', 'c', 'a', 'c', 'c']
Categories (2, object): ['a', 'c']
```
