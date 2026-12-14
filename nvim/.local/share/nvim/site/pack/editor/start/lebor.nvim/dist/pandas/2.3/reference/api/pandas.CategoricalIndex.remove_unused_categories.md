[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.remove_unused_categories

# pandas.CategoricalIndex.remove_unused_categories

## `CategoricalIndex.remove_unused_categories(*args, **kwargs)`

Remove categories which are not used.

**Returns:**

**Categorical**

Categorical with unused categories dropped.

> **See also**
>
> **[`rename_categories`](pandas.CategoricalIndex.rename_categories.md#pandas.CategoricalIndex.rename_categories)**
>
> Rename categories.
>
> **[`reorder_categories`](pandas.CategoricalIndex.reorder_categories.md#pandas.CategoricalIndex.reorder_categories)**
>
> Reorder categories.
>
> **[`add_categories`](pandas.CategoricalIndex.add_categories.md#pandas.CategoricalIndex.add_categories)**
>
> Add new categories.
>
> **[`remove_categories`](pandas.CategoricalIndex.remove_categories.md#pandas.CategoricalIndex.remove_categories)**
>
> Remove the specified categories.
>
> **[`set_categories`](pandas.CategoricalIndex.set_categories.md#pandas.CategoricalIndex.set_categories)**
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
