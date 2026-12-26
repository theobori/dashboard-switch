;;; dashboard-switch.el --- Switch between your dashboard configurations  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Théo Bori

;; Author: Théo Bori <theobori@disroot.org>
;; Maintainer: Théo Bori <theobori@disroot.org>
;; Keywords: tools
;; URL: https://github.com/theobori/dashboard-switch
;; Version: 1.0.0
;; Package-Requires: ((emacs "30.1") (dashboard "1.8.0"))

;; This file is NOT part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Switch between your dashboard configurations.

(require 'dashboard)
(require 'dashboard-widgets)
(require 'cl-lib)

(defgroup dashboard-switch ()
  "Switch between your dashboard configurations."
  :group 'tools
  :link '(url-link :tag "GitHub Repository" "https://github.com/theobori/dashboard-switch"))

;;;; User options and variables

(defvar dashboard-switch--names nil
  "A list of the declared dashboard names. Don't edit this variable
yourself, it must be managed only by the `dashboard-switch-dashboards'
setter.")

(defvar dashboard-switch-name nil
  "The current dashboard name. Don't edit this variable yourself, it must
be managed only by the `dashboard-switch' function.")

(defvar dashboard-switch--index 0
  "The current dashboard index. Don't edit this variable yourself, it must
be managed only by the `dashboard-switch' function.")

(defconst dashboard-switch--customization-symbols
  (mapcar #'car
	  (custom-group-members 'dashboard nil))
  "Every dashboard customization symbols available.")

(defun dashboard-switch--customizations-choice-type ()
  "Returns choice type for custom variables based on
`dashboard-switch--customizations-choice-type'."
  (append '(choice)
	  (mapcar (lambda (symbol)
		    (list 'const :tag (symbol-name symbol) symbol))
		  dashboard-switch--customization-symbols)))

(defcustom dashboard-switch-dashboards
  nil
  "Association list for declaring your dashboards configurations. The keys
should be a dashboard name/identifier. Each value should be a
association list where key is a dashboard customization symbol
associated to its value."
  :type  `(alist
	   :key-type string
	   :value-type (alist
			:key-type ,(dashboard-switch--customizations-choice-type)))
  :set (lambda (symbol value)
	 (set-default-toplevel-value symbol value)
	 (setq dashboard-switch--names (mapcar #'car value)))
  :group 'dashboard-switch)

(defcustom dashboard-switch-before-hook nil
  "Hook that is run before the `dashboard-switch' function is called."
  :group 'dashboard-switch
  :type 'hook)

(defcustom dashboard-switch-after-hook nil
  "Hook that is run after the `dashboard-switch' function is called."
  :group 'dashboard-switch
  :type 'hook)

;;;; Functions and Emacs user commands

(defun dashboard--switch (name)
  "Switch to one of your declared dashboards associated to NAME."
  (let ((customizations (cdr (assoc name dashboard-switch-dashboards))))
    (unless customizations
      (error "The dashboard %s does not exist." name))
    (mapc (lambda (customization)
	    (let* ((customization-symbol (car customization))
		   (customization-value (cdr customization))
		   (customization-name (symbol-name customization-symbol)))
	      (unless (custom-variable-p customization-symbol)
		(error "The customization symbol %s is not a custom variable" customization-name))
	      ;; this check has O(n) time complexity, maybe I
	      ;; should keep `dashboard-switch--customization-symbols'
	      ;; to keep the order and create a hash table variable.
	      (unless (memq customization-symbol dashboard-switch--customization-symbols)
		(error "The customization symbol %s is not allowed." customization-name))
	      (customize-set-variable customization-symbol customization-value)))
	  customizations))
  (setq dashboard-switch-name name
	dashboard-switch--index (cl-position name dashboard-switch--names :test #'equal))
  (when (string-equal dashboard-buffer-name (buffer-name (current-buffer)))
    (dashboard-refresh-buffer)))

(defun dashboard-switch (name)
  "Switch to one of your declared dashboards associated to NAME."
  (interactive (list (completing-read (format-prompt "Select a dashboard" dashboard-switch--names)
				      dashboard-switch--names nil t)))
  (run-hooks 'dashboard-switch-before-hook)
  (dashboard--switch name)
  (run-hooks 'dashboard-switch-after-hook))

(defun dashboard-switch--get-current ()
  "Returns a alist reprensenting the current dashboard configuration, as
explained in `dashboard-switch-dashboards' docstring."
  (let ((current))
    (mapc (lambda (symbol)
	    (when (boundp symbol)
	      (push (cons symbol (symbol-value symbol)) current)))
	  dashboard-switch--customization-symbols)
    current))

(defun dashboard-switch-save-current (name)
  "Save the current dashboard configuration into
`dashboard-switch-dashboards'."
  (interactive (list (completing-read (format-prompt "Dashboard name" nil) nil)))
  (customize-set-variable 'dashboard-switch-dashboards
			  (append (assoc-delete-all name dashboard-switch-dashboards)
				  (list (append (list name) (dashboard-switch--get-current))))))

(defun dashboard-switch--nth (n)
  "Switch to the dashboard at index N, it is relative to
`dashboard-switch--names'."
  (setq n (let ((names-length (length dashboard-switch--names)))
	    (cond ((>= n names-length) 0)
		  ((< n 0) (1- names-length))
		  (t n))))
  (dashboard-switch (nth n dashboard-switch--names)))

(defun dashboard-switch-random ()
  "Randomly select a dashboard name then it calls `dashboard-switch'."
  (interactive)
  (dashboard-switch--nth (random (length dashboard-switch--names))))

(defun dashboard-switch-next ()
  "Switch to the next dashboard, it is relative to
`dashboard-switch--index' and `dashboard-switch--names'."
  (interactive)
  (dashboard-switch--nth (1+ dashboard-switch--index)))

(defun dashboard-switch-previous ()
  "Switch to the previous dashboard, it is relative to
`dashboard-switch--index' and `dashboard-switch--names'."
  (interactive)
  (dashboard-switch--nth (1- dashboard-switch--index)))

;;; Code
(provide 'dashboard-switch)

;;; dashboard-switch.el ends here
