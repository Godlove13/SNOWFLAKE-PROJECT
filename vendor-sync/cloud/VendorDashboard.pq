let
    Source = Snowflake.Databases("YOUR_HOST.snowflakecomputing.com", "YOUR_WAREHOUSE"),
    Database = Source{[Name="YOUR_DATABASE",Kind="Database"]}[Data],
    Analytics = Database{[Name="VENDOR_ANALYTICS",Kind="Schema"]}[Data],
    Directory = Analytics{[Name="VENDOR_DIRECTORY",Kind="View"]}[Data]
in
    Directory
