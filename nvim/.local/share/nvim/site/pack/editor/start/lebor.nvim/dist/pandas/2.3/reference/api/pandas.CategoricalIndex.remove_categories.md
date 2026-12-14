[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.remove_categories

# pandas.CategoricalIndex.remove_categories

## `CategoricalIndex.remove_categories(*args, **kwargs)`

Remove the specified categories.

*removals* must be included in the old categories. Values which were in the removed categories will be set to NaN

**Parameters:**

**removals** : category or list of categories

The categories which should be removed.

**Returns:**

**Categorical**

Categorical with removed categories.

**Raises:**

**ValueError**

If the removals are not contained in the categories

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
> **[`remove_unused_categories`](pandas.CategoricalIndex.remove_unused_categories.md#pandas.CategoricalIndex.remove_unused_categories)**
>
> Remove categories which are not used.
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
>>> c.remove_categories(['d', 'a'])
[NaN, 'c', 'b', 'c', NaN]
Categories (2, object): ['b', 'c']
```
