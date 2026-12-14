[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.repeat

# pandas.api.extensions.ExtensionArray.repeat

## `ExtensionArray.repeat(repeats, axis=None)`

Repeat elements of a ExtensionArray.

Returns a new ExtensionArray where each element of the current ExtensionArray is repeated consecutively a given number of times.

**Parameters:**

**repeats** : int or array of ints

The number of repetitions for each element. This should be a non-negative integer. Repeating 0 times will return an empty ExtensionArray.

**axis** : None

Must be `None`. Has no effect but is accepted for compatibility with numpy.

**Returns:**

**ExtensionArray**

Newly created ExtensionArray with repeated elements.

> **See also**
>
> **`Series.repeat`**
>
> Equivalent function for Series.
>
> **`Index.repeat`**
>
> Equivalent function for Index.
>
> **[`numpy.repeat`](https://numpy.org/doc/stable/reference/generated/numpy.repeat.html#numpy.repeat)**
>
> Similar method for [`numpy.ndarray`](https://numpy.org/doc/stable/reference/generated/numpy.ndarray.html#numpy.ndarray).
>
> **[`ExtensionArray.take`](pandas.api.extensions.ExtensionArray.take.md#pandas.api.extensions.ExtensionArray.take)**
>
> Take arbitrary positions.

**Examples**

```python
>>> cat = pd.Categorical(['a', 'b', 'c'])
>>> cat
['a', 'b', 'c']
Categories (3, object): ['a', 'b', 'c']
>>> cat.repeat(2)
['a', 'a', 'b', 'b', 'c', 'c']
Categories (3, object): ['a', 'b', 'c']
>>> cat.repeat([1, 2, 3])
['a', 'b', 'b', 'c', 'c', 'c']
Categories (3, object): ['a', 'b', 'c']
```
