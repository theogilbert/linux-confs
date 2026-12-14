[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.add_categories

# pandas.CategoricalIndex.add_categories

## `CategoricalIndex.add_categories(*args, **kwargs)`

Add new categories.

*new_categories* will be included at the last/highest place in the categories and will be unused directly after this call.

**Parameters:**

**new_categories** : category or list-like of category

The new categories to be included.

**Returns:**

**Categorical**

Categorical with new categories added.

**Raises:**

**ValueError**

If the new categories include old categories or do not validate as categories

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
> **[`remove_categories`](pandas.CategoricalIndex.remove_categories.md#pandas.CategoricalIndex.remove_categories)**
>
> Remove the specified categories.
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
>>> c = pd.Categorical(['c', 'b', 'c'])
>>> c
['c', 'b', 'c']
Categories (2, object): ['b', 'c']
```

```python
>>> c.add_categories(['d', 'a'])
['c', 'b', 'c']
Categories (4, object): ['b', 'c', 'd', 'a']
```
