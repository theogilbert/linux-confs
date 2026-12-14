[pandas 2.3.3 documentation](../index.md) » Getting started

# Getting started

## Installation

Working with conda?

pandas is part of the [Anaconda](https://docs.continuum.io/anaconda/) distribution and can be installed with Anaconda or Miniconda:

```bash
conda install -c conda-forge pandas
```

Prefer pip?

pandas can be installed via pip from [PyPI](https://pypi.org/project/pandas).

```bash
pip install pandas
```

In-depth instructions?

Installing a specific version? Installing from source? Check the advanced installation page.

[Learn more](install.md#install)

## Intro to pandas

What kind of data does pandas handle?

[Straight to tutorial…](intro_tutorials/01_table_oriented.md#min-tut-01-tableoriented)

When working with tabular data, such as data stored in spreadsheets or databases, pandas is the right tool for you. pandas will help you to explore, clean, and process your data. In pandas, a data table is called a [`DataFrame`](../reference/api/pandas.DataFrame.md#pandas.DataFrame).

[To introduction tutorial](intro_tutorials/01_table_oriented.md#min-tut-01-tableoriented) [To user guide](../user_guide/dsintro.md#dsintro)

How do I read and write tabular data?

[Straight to tutorial…](intro_tutorials/02_read_write.md#min-tut-02-read-write)

pandas supports the integration with many file formats or data sources out of the box (csv, excel, sql, json, parquet,…). Importing data from each of these data sources is provided by function with the prefix `read_*`. Similarly, the `to_*` methods are used to store data.

[To introduction tutorial](intro_tutorials/02_read_write.md#min-tut-02-read-write) [To user guide](../user_guide/io.md#io)

How do I select a subset of a table?

[Straight to tutorial…](intro_tutorials/03_subset_data.md#min-tut-03-subset)

Selecting or filtering specific rows and/or columns? Filtering the data on a condition? Methods for slicing, selecting, and extracting the data you need are available in pandas.

[To introduction tutorial](intro_tutorials/03_subset_data.md#min-tut-03-subset) [To user guide](../user_guide/indexing.md#indexing)

How to create plots in pandas?

[Straight to tutorial…](intro_tutorials/04_plotting.md#min-tut-04-plotting)

pandas provides plotting your data out of the box, using the power of Matplotlib. You can pick the plot type (scatter, bar, boxplot,…) corresponding to your data.

[To introduction tutorial](intro_tutorials/04_plotting.md#min-tut-04-plotting) [To user guide](../user_guide/visualization.md#visualization)

How to create new columns derived from existing columns?

[Straight to tutorial…](intro_tutorials/05_add_columns.md#min-tut-05-columns)

There is no need to loop over all rows of your data table to do calculations. Data manipulations on a column work elementwise. Adding a column to a [`DataFrame`](../reference/api/pandas.DataFrame.md#pandas.DataFrame) based on existing data in other columns is straightforward.

[To introduction tutorial](intro_tutorials/05_add_columns.md#min-tut-05-columns) [To user guide](../user_guide/dsintro.md#basics-dataframe-sel-add-del)

How to calculate summary statistics?

[Straight to tutorial…](intro_tutorials/06_calculate_statistics.md#min-tut-06-stats)

Basic statistics (mean, median, min, max, counts…) are easily calculable. These or custom aggregations can be applied on the entire data set, a sliding window of the data, or grouped by categories. The latter is also known as the split-apply-combine approach.

[To introduction tutorial](intro_tutorials/06_calculate_statistics.md#min-tut-06-stats) [To user guide](../user_guide/groupby.md#groupby)

How to reshape the layout of tables?

[Straight to tutorial…](intro_tutorials/07_reshape_table_layout.md#min-tut-07-reshape)

Change the structure of your data table in multiple ways. You can [`melt()`](../reference/api/pandas.melt.md#pandas.melt) your data table from wide to long/tidy form or [`pivot()`](../reference/api/pandas.pivot.md#pandas.pivot) from long to wide format. With aggregations built-in, a pivot table is created with a single command.

[To introduction tutorial](intro_tutorials/07_reshape_table_layout.md#min-tut-07-reshape) [To user guide](../user_guide/reshaping.md#reshaping)

How to combine data from multiple tables?

[Straight to tutorial…](intro_tutorials/08_combine_dataframes.md#min-tut-08-combine)

Multiple tables can be concatenated both column wise and row wise as database-like join/merge operations are provided to combine multiple tables of data.

[To introduction tutorial](intro_tutorials/08_combine_dataframes.md#min-tut-08-combine) [To user guide](../user_guide/merging.md#merging)

How to handle time series data?

[Straight to tutorial…](intro_tutorials/09_timeseries.md#min-tut-09-timeseries)

pandas has great support for time series and has an extensive set of tools for working with dates, times, and time-indexed data.

[To introduction tutorial](intro_tutorials/09_timeseries.md#min-tut-09-timeseries) [To user guide](../user_guide/timeseries.md#timeseries)

How to manipulate textual data?

[Straight to tutorial…](intro_tutorials/10_text_data.md#min-tut-10-text)

Data sets do not only contain numerical data. pandas provides a wide range of functions to clean textual data and extract useful information from it.

[To introduction tutorial](intro_tutorials/10_text_data.md#min-tut-10-text) [To user guide](../user_guide/text.md#text)

## Coming from…

Are you familiar with other software for manipulating tabular data? Learn the pandas-equivalent operations compared to software you already know:

The [R programming language](https://www.r-project.org/) provides the `data.frame` data structure and multiple packages, such as [tidyverse](https://www.tidyverse.org) use and extend `data.frame` for convenient data handling functionalities similar to pandas.

[Learn more](comparison/comparison_with_r.md#compare-with-r)

Already familiar to `SELECT`, `GROUP BY`, `JOIN`, etc.? Most of these SQL manipulations do have equivalents in pandas.

[Learn more](comparison/comparison_with_sql.md#compare-with-sql)

The `data set` included in the [STATA](https://en.wikipedia.org/wiki/Stata) statistical software suite corresponds to the pandas `DataFrame`. Many of the operations known from STATA have an equivalent in pandas.

[Learn more](comparison/comparison_with_stata.md#compare-with-stata)

Users of [Excel](https://en.wikipedia.org/wiki/Microsoft_Excel) or other spreadsheet programs will find that many of the concepts are transferrable to pandas.

[Learn more](comparison/comparison_with_spreadsheets.md#compare-with-spreadsheets)

The [SAS](https://en.wikipedia.org/wiki/SAS_%28software%29) statistical software suite also provides the `data set` corresponding to the pandas `DataFrame`. Also SAS vectorized operations, filtering, string processing operations, and more have similar functions in pandas.

[Learn more](comparison/comparison_with_sas.md#compare-with-sas)

## Tutorials

For a quick overview of pandas functionality, see [10 Minutes to pandas](../user_guide/10min.md#min).

You can also reference the pandas [cheat sheet](https://pandas.pydata.org/Pandas_Cheat_Sheet.pdf) for a succinct guide for manipulating data with pandas.

The community produces a wide variety of tutorials available online. Some of the material is enlisted in the community contributed [Community tutorials](tutorials.md#communitytutorials).
