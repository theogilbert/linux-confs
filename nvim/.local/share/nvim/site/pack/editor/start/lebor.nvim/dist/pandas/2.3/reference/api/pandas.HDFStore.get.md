[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Input/output](../io.md) » pandas.HDFStore.get

# pandas.HDFStore.get

## `HDFStore.get(key)`

Retrieve pandas object stored in file.

**Parameters:**

**key** : str

**Returns:**

**object**

Same type as object stored in file.

**Examples**

```python
>>> df = pd.DataFrame([[1, 2], [3, 4]], columns=['A', 'B'])
>>> store = pd.HDFStore("store.h5", 'w')
>>> store.put('data', df)
>>> store.get('data')
>>> store.close()
```
