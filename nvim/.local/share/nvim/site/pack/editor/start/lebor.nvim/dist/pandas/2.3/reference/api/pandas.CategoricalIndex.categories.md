[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.categories

# pandas.CategoricalIndex.categories

## `property CategoricalIndex.categories`

The categories of this categorical.

Setting assigns new values to each category (effectively a rename of each individual category).

The assigned value has to be a list-like object. All items must be unique and the number of items in the new categories must be the same as the number of items in the old categories.

**Raises:**

**ValueError**

If the new categories do not validate as categories or if the number of new categories is unequal the number of old categories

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
> **[`remove_unused_categories`](pandas.CategoricalIndex.remove_unused_categories.md#pandas.CategoricalIndex.remove_unused_categories)**
>
> Remove categories which are not used.
>
> **[`set_categories`](pandas.CategoricalIndex.set_categories.md#pandas.CategoricalIndex.set_categories)**
>
> Set the categories to the specified ones.

**Examples**

For [`pandas.Series`](pandas.Series.md#pandas.Series):

```python
>>> ser = pd.Series(['a', 'b', 'c', 'a'], dtype='category')
>>> ser.cat.categories
Index(['a', 'b', 'c'], dtype='object')
```

```python
>>> raw_cat = pd.Categorical(['a', 'b', 'c', 'a'], categories=['b', 'c', 'd'])
>>> ser = pd.Series(raw_cat)
>>> ser.cat.categories
Index(['b', 'c', 'd'], dtype='object')
```

For [`pandas.Categorical`](pandas.Categorical.md#pandas.Categorical):

```python
>>> cat = pd.Categorical(['a', 'b'], ordered=True)
>>> cat.categories
Index(['a', 'b'], dtype='object')
```

For [`pandas.CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex):

```python
>>> ci = pd.CategoricalIndex(['a', 'c', 'b', 'a', 'c', 'b'])
>>> ci.categories
Index(['a', 'b', 'c'], dtype='object')
```

```python
>>> ci = pd.CategoricalIndex(['a', 'c'], categories=['c', 'b', 'a'])
>>> ci.categories
Index(['c', 'b', 'a'], dtype='object')
```
