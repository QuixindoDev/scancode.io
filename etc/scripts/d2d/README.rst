Run ScanCode.io Mapping Script
==============================

This script executes the ``map_deploy_to_develop`` mapping workflow from
ScanCode.io inside a Docker container. It optionally spins up a temporary
PostgreSQL instance when needed. The script copies the specified input files to
a working directory, runs the mapping, writes the output to a file, and cleans
up afterward.

Usage
-----

.. code-block:: bash

   ./map-deploy-to-develop.sh <from-path> <to-path> <output-file> [--options "<options>"] [--spin-db] [--port <db-port>]

Arguments
---------

+-------------------+-------------------------------------------------------------+
| Argument          | Description                                                 |
+===================+=============================================================+
| ``from-path``     | Path to the base deployment/scan file (positional)          |
+-------------------+-------------------------------------------------------------+
| ``to-path``       | Path to the target deployment/scan file (positional)        |
+-------------------+-------------------------------------------------------------+
| ``output-file``   | File where ScanCode.io output will be written (positional)  |
+-------------------+-------------------------------------------------------------+
| ``--options``     | D2D pipeline parameters (optional, can be empty ``""``)     |
+-------------------+-------------------------------------------------------------+
| ``--spin-db``     | Flag to start a temporary PostgreSQL container (no value)   |
+-------------------+-------------------------------------------------------------+
| ``--port``        | Port to bind/connect Postgres (default: ``5432``)           |
+-------------------+-------------------------------------------------------------+


Example
-------

Run mapping without database:

.. code-block:: bash

   ./map-deploy-to-develop.sh ./from.tar.gz ./to.whl results.json

Run mapping with database on a custom port:

.. code-block:: bash

   ./map-deploy-to-develop.sh ./from.tar.gz ./to.whl output.json --options "Python,Java" --spin-db --port 5433

Script Actions
--------------

1. Validates required arguments
2. Starts PostgreSQL in Docker (if ``--spin-db`` is provided)
3. Creates a temporary working directory (via ``mktemp -d``)
4. Copies input files into separate ``from/`` and ``to/`` subdirectories
5. Runs ScanCode.io mapping step:

   .. code-block:: text

      run map_deploy_to_develop:<D2D_OPTIONS> \
          "/code/from/<from-file>:from,/code/to/<to-file>:to"

6. Writes mapping output into ``output-file``
7. Cleans up temp directory
8. Stops DB container if it was started

Dependencies
------------

* Bash
* Docker
* Docker Compose
* Local filesystem permissions for creating a temporary directory and writing output


Before running the script
-------------------------

If the script is not already executable, grant execute permissions:

.. code-block:: bash

   chmod +x map-deploy-to-develop.sh

Then execute:

.. code-block:: bash

   ./map-deploy-to-develop.sh ...
