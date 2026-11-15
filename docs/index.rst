.. meta::
    :description: ECS Files Composer input config
    :keywords: AWS, AWS ECS, Docker, Compose, docker-compose, AWS S3, AWS SSM, Secrets, Configuration

===================
ECS Files Composer
===================


.. image:: https://img.shields.io/pypi/v/ecs_files_composer.svg
        :target: https://pypi.python.org/pypi/ecs_files_composer

.. image:: https://codebuild.eu-west-1.amazonaws.com/badges?uuid=eyJlbmNyeXB0ZWREYXRhIjoiRWk3VUhxUi9peEdZRGs2cGFiTk5XM0VDK1FEQTBMN2JTdHh5b091NTVVdFd3RmpoM1lpdGkrTGtTZDJzVCt5dDBCc3Zsc0dXWHI5RHJRSG82UFJNdUJzPSIsIml2UGFyYW1ldGVyU3BlYyI6InJlYXlBWStNMDVZNEoyMnQiLCJtYXRlcmlhbFNldFNlcmlhbCI6MX0%3D&branch=main


What does it do?
=================

ECS Files Composer, although can be used in EKS and other Docker context, is a small program that will allow users
to define files they need pulled out of AWS Services, such as AWS S3 or AWS SSM Parameter Store, and load the content
to a given location, adding builtin capabilities to set file ownership, mode, and other handy features.

The configuration of the job to perform can be written in YAML or JSON (see examples), so long as they comply to a given
schema.

Why use it?
============

Having your core application, when reliant on configuration files, can be tricky to start in a way that the configuration
needs to be pulled first and then started. This can add un-necessary complexity and logic to the application.
And some docker images you might pull off the shelves from DockerHub do not necessarily allow for configuration override
from environment variables.

By using a sidecar that handles all of that logic, you delegate all of these activities to it. And with the ability to define
which container to start first with success criteria, you also ensure that your application won't start without the configuration
files it needs.

.. hint::

    This app / docker image can be used in any context, locally, on-premise, with Docker, on AWS ECS / EKS or in other cloud platforms.

How to use it ?
=================

CLI
------------

.. code-block:: bash


    usage: ecs_files_composer [-h] [-f FILE_PATH | -e ENV_VAR | --from-ssm SSM_CONFIG | --from-s3 S3_CONFIG | --from-secrets SECRET_CONFIG]
                              [--role-arn ROLE_ARN] [--decode-base64] [--context {jinja2,plain}] [--override-init-folder FOLDER]
                              [--dump-ecs-details] [--print-generated-config]

The configuration source is **mutually exclusive**: pick exactly one of ``-f/-e/--from-ssm/--from-s3/--from-secrets``.
If none of these is given, ECS Files Composer falls back to the :ref:`ECS_CONFIG_CONTENT <config_env_vars>` environment variable.

.. list-table:: Options
   :widths: 25 75
   :header-rows: 1

   * - Option
     - Description
   * - ``-f``, ``--from-file`` *FILE_PATH*
     - Configuration for execution from a local file (JSON or YAML).
   * - ``-e``, ``--from-env-var`` *ENV_VAR*
     - Name of the environment variable that holds the configuration.
   * - ``--from-ssm`` *SSM_CONFIG*
     - Name of the SSM Parameter that holds the configuration.
   * - ``--from-s3`` *S3_CONFIG*
     - S3 URI (``s3://bucket/key``) of the configuration object.
   * - ``--from-secrets`` *SECRET_CONFIG*
     - Secret id in AWS Secrets Manager that holds the configuration.
   * - ``--role-arn`` *ROLE_ARN*
     - IAM Role ARN to assume for retrieving the configuration itself.
   * - ``--decode-base64``
     - Set when the configuration content is base64 encoded.
   * - ``--context`` *{jinja2,plain}*
     - Renderer to apply to the configuration. Default is ``jinja2``.
   * - ``--override-init-folder`` *FOLDER*
     - Folder in which to write the intermediate rendered configuration file.
   * - ``--dump-ecs-details``
     - On startup, dump the ECS task/container metadata to stdout.
   * - ``--print-generated-config``
     - Print the generated (rendered) configuration.

docker
----------------

.. code-block:: bash

    docker run public.ecr.aws/compose-x/ecs-files-composer:${VERSION:-latest}
    docker run -v $PWD:/ /var/tmp:/public.ecr.aws/compose-x/ecs-files-composer:${VERSION:-latest} -f files.yaml

.. attention::

    The default user is root to avoid running into issues when using chmod/chown and other commands.
    Change behaviour at your own risks.

docker-compose
---------------

.. literalinclude:: ../docker-compose.yaml


.. toctree::
    :maxdepth: 2
    :caption: Contents:

    installation
    input
    features
    jinja2_functions_filters
    commands
    certificates
    examples
    modules
    contributing
    authors
    history

Indices and tables
==================
* :ref:`genindex`
* :ref:`modindex`
* :ref:`search`
