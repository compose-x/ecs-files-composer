
.. _example_url:

.. highlight:: shell

Downloading files from a URL
==============================

The ``Url`` source lets you download a file from an arbitrary URL. When the file is not publicly accessible, you can
provide basic authentication credentials.

.. warning::

    Avoid putting the basic auth credentials in plain text in the configuration, unless the configuration itself is
    served from AWS Secrets Manager. Prefer injecting the credentials from environment variables, as shown below.

.. code-block:: yaml
    :caption: input.yaml

    files:
      /tmp/public.json:
        source:
          Url:
            Url: https://ifconfig.me/all.json

      /tmp/protected.conf:
        source:
          Url:
            Url: ${PROTECTED_FILE_URL}
            BasicAuth:
              Username: ${PROTECTED_FILE_USERNAME}
              Password: ${PROTECTED_FILE_PASSWORD}

.. code-block:: console
    :caption: In CLI

    ecs_files_composer -f input.yaml

.. code-block:: yaml
    :caption: In docker-compose

    services:
      files-sidecar:
        image: public.ecr.aws/compose-x/ecs-files-composer:${VERSION:-latest}
        environment:
          PROTECTED_FILE_URL: https://example.com/protected.conf
          PROTECTED_FILE_USERNAME: user
          PROTECTED_FILE_PASSWORD: password
        command: -f input.yaml
