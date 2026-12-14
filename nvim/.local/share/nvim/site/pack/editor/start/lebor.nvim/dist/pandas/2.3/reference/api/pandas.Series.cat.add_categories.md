[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.cat.add_categories

# pandas.Series.cat.add_categories

## `Series.cat.add_categories(*args, **kwargs)`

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
> **[`rename_categories`](pandas.Series.cat.rename_categories.md#pandas.Series.cat.rename_categories)**
>
> Rename categories.
>
> **[`reorder_categories`](pandas.Series.cat.reorder_categories.md#pandas.Series.cat.reorder_categories)**
>
> Reorder categories.
>
> **[`remove_categories`](pandas.Series.cat.remove_categories.md#pandas.Series.cat.remove_categories)**
>
> Remove the specified categories.
>
> **[`remove_unused_categories`](pandas.Series.cat.remove_unused_categories.md#pandas.Series.cat.remove_unused_categories)**
>
> Remove categories which are not used.
>
> **[`set_categories`](pandas.Series.cat.set_categories.md#pandas.Series.cat.set_categories)**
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
