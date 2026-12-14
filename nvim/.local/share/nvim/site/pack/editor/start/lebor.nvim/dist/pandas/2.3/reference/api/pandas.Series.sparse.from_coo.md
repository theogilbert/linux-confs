[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.sparse.from_coo

# pandas.Series.sparse.from_coo

## `classmethod Series.sparse.from_coo(A, dense_index=False)`

Create a Series with sparse values from a scipy.sparse.coo_matrix.

**Parameters:**

**A** : scipy.sparse.coo_matrix

**dense_index** : bool, default False

If False (default), the index consists of only the coords of the non-null entries of the original coo_matrix. If True, the index consists of the full sorted (row, col) coordinates of the coo_matrix.

**Returns:**

**s** : Series

A Series with sparse values.

**Examples**

```python
>>> from scipy import sparse
```

```python
>>> A = sparse.coo_matrix(
...     ([3.0, 1.0, 2.0], ([1, 0, 0], [0, 2, 3])), shape=(3, 4)
... )
>>> A
<COOrdinate sparse matrix of dtype 'float64'
    with 3 stored elements and shape (3, 4)>
```

```python
>>> A.todense()
matrix([[0., 0., 1., 2.],
[3., 0., 0., 0.],
[0., 0., 0., 0.]])
```

```python
>>> ss = pd.Series.sparse.from_coo(A)
>>> ss
0  2    1.0
   3    2.0
1  0    3.0
dtype: Sparse[float64, nan]
```
